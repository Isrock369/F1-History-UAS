import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/openf1_models.dart';

class OpenF1Exception implements Exception {
  final String message;
  const OpenF1Exception(this.message);
  @override
  String toString() => message;
}

class _CacheEntry {
  final DateTime created;
  final List<dynamic> data;
  const _CacheEntry(this.created, this.data);
}

class OpenF1Service {
  static const String baseUrl = 'https://api.openf1.org/v1';

  /// Public historical access is free, but the server can still throttle
  /// bursts. Keep calls serialized and spaced apart instead of firing several
  /// requests at the exact same moment.
  static const Duration _minimumGap = Duration(milliseconds: 900);
  static const Duration _cacheTtl = Duration(minutes: 30);
  static const int _maxRateLimitRetries = 4;

  final http.Client _client;
  final Map<String, _CacheEntry> _cache = {};
  Future<void> _queue = Future<void>.value();
  DateTime? _lastRequestAt;

  OpenF1Service({http.Client? client}) : _client = client ?? http.Client();

  Future<List<dynamic>> _get(String endpoint, Map<String, String> query) {
    final uri = Uri.parse('$baseUrl/$endpoint').replace(queryParameters: query);
    final key = uri.toString();

    final cached = _cache[key];
    if (cached != null &&
        DateTime.now().difference(cached.created) < _cacheTtl) {
      return Future<List<dynamic>>.value(cached.data);
    }

    final completer = Completer<List<dynamic>>();

    _queue = _queue.then((_) async {
      try {
        final data = await _performGet(uri);
        _cache[key] = _CacheEntry(DateTime.now(), data);
        completer.complete(data);
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });

    return completer.future;
  }

  Future<void> _waitForRequestSlot() async {
    final last = _lastRequestAt;
    if (last != null) {
      final elapsed = DateTime.now().difference(last);
      if (elapsed < _minimumGap) {
        await Future<void>.delayed(_minimumGap - elapsed);
      }
    }
    _lastRequestAt = DateTime.now();
  }

  Future<List<dynamic>> _performGet(Uri uri) async {
    for (var attempt = 0; attempt <= _maxRateLimitRetries; attempt++) {
      await _waitForRequestSlot();

      http.Response res;
      try {
        res = await _client.get(
          uri,
          headers: const {'Accept': 'application/json'},
        ).timeout(const Duration(seconds: 25));
      } on TimeoutException {
        throw const OpenF1Exception(
          'Server terlalu lama merespons. Coba lagi beberapa saat.',
        );
      } catch (_) {
        throw const OpenF1Exception(
          'Tidak dapat terhubung. Periksa koneksi internet.',
        );
      }

      if (res.statusCode == 401 || res.statusCode == 403) {
        throw const OpenF1Exception(
          'Data sesi ini belum tersedia. Pilih sesi yang sudah selesai.',
        );
      }

      if (res.statusCode == 429) {
        if (attempt == _maxRateLimitRetries) {
          throw const OpenF1Exception(
            'Terlalu banyak permintaan. Tunggu sekitar 10–20 detik lalu tekan Coba Lagi.',
          );
        }

        final retryAfter = int.tryParse(res.headers['retry-after'] ?? '');
        final fallbackSeconds = 2 * (attempt + 1);
        final waitSeconds = retryAfter != null && retryAfter > 0
            ? retryAfter
            : fallbackSeconds;
        await Future<void>.delayed(Duration(seconds: waitSeconds));
        continue;
      }

      if (res.statusCode != 200) {
        throw OpenF1Exception('Server HTTP ${res.statusCode}');
      }

      dynamic parsed;
      try {
        parsed = jsonDecode(res.body);
      } catch (_) {
        throw const OpenF1Exception('Respons server tidak dapat dibaca.');
      }

      if (parsed is! List) {
        throw const OpenF1Exception('Format data tidak dikenali.');
      }

      return parsed;
    }

    throw const OpenF1Exception('Gagal mengambil data.');
  }

  Future<List<Meeting>> meetings(int year) async {
    final raw = await _get('meetings', {'year': '$year'});
    final out = raw
        .map((e) => Meeting.fromJson(Map<String, dynamic>.from(e)))
        .where((m) => m.name.toLowerCase().contains('grand prix'))
        .toList();
    out.sort((a, b) => a.dateStart.compareTo(b.dateStart));
    return out;
  }

  Future<List<Session>> sessions(int meetingKey) async {
    final raw = await _get('sessions', {'meeting_key': '$meetingKey'});
    final out = raw
        .map((e) => Session.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    out.sort((a, b) => a.dateStart.compareTo(b.dateStart));
    return out;
  }

  Future<Map<int, Driver>> drivers(int sessionKey) async {
    final raw = await _get('drivers', {'session_key': '$sessionKey'});
    final out = raw
        .map((e) => Driver.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    return {for (final d in out) d.number: d};
  }

  Future<List<SessionResult>> sessionResults(int sessionKey) async {
    final raw = await _get('session_result', {'session_key': '$sessionKey'});
    final out = raw
        .map((e) => SessionResult.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    // OpenF1 dapat mengembalikan position = 0 untuk pembalap yang
    // tidak memiliki posisi klasifikasi resmi (mis. DNF/DNS/DSQ).
    // Posisi 0 harus selalu ditempatkan setelah seluruh posisi valid.
    out.sort((a, b) {
      final aPos = a.position <= 0 ? 999 : a.position;
      final bPos = b.position <= 0 ? 999 : b.position;
      final byPosition = aPos.compareTo(bPos);
      if (byPosition != 0) return byPosition;

      // Untuk sesama position 0, pembalap dengan lap lebih banyak
      // ditampilkan lebih dahulu agar urutannya tetap masuk akal.
      return b.numberOfLaps.compareTo(a.numberOfLaps);
    });
    return out;
  }

  Future<List<DriverStanding>> driverStandings(int sessionKey) async {
    final raw = await _get(
      'championship_drivers',
      {'session_key': '$sessionKey'},
    );
    final out = raw
        .map((e) => DriverStanding.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    out.sort((a, b) => a.positionCurrent.compareTo(b.positionCurrent));
    return out;
  }

  Future<List<TeamStanding>> teamStandings(int sessionKey) async {
    final raw = await _get(
      'championship_teams',
      {'session_key': '$sessionKey'},
    );
    final out = raw
        .map((e) => TeamStanding.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    out.sort((a, b) => a.positionCurrent.compareTo(b.positionCurrent));
    return out;
  }

  // ---------------------------------------------------------------------------
  // UAS: endpoint tambahan
  // ---------------------------------------------------------------------------

  /// Seluruh sesi dalam satu musim (dipakai halaman Jadwal & Pengingat).
  Future<List<Session>> seasonSessions(int year) async {
    final raw = await _get('sessions', {'year': '$year'});
    final out = raw
        .map((e) => Session.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    out.sort((a, b) => a.dateStart.compareTo(b.dateStart));
    return out;
  }

  /// Data cuaca per menit untuk satu sesi.
  Future<List<WeatherSample>> weather(int sessionKey) async {
    final raw = await _get('weather', {'session_key': '$sessionKey'});
    return _weatherFrom(raw);
  }

  /// Data cuaca seluruh sesi dalam satu Grand Prix (satu permintaan).
  Future<List<WeatherSample>> meetingWeather(int meetingKey) async {
    final raw = await _get('weather', {'meeting_key': '$meetingKey'});
    return _weatherFrom(raw);
  }

  List<WeatherSample> _weatherFrom(List<dynamic> raw) {
    final out = raw
        .map((e) => WeatherSample.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  /// Pesan Race Control (bendera, safety car, investigasi, penalti).
  Future<List<RaceControlMessage>> raceControl(int sessionKey) async {
    final raw = await _get('race_control', {'session_key': '$sessionKey'});
    final out = raw
        .map((e) => RaceControlMessage.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }
}

final openF1 = OpenF1Service();

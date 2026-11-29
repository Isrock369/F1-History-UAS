import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/circuits.dart';
import '../models/openf1_models.dart';
import '../models/weather_models.dart';

class WeatherException implements Exception {
  final String message;
  const WeatherException(this.message);
  @override
  String toString() => message;
}

class GeoPoint {
  final double latitude, longitude;
  final String name;
  const GeoPoint(this.latitude, this.longitude, this.name);
}

/// UAS: prakiraan cuaca berdasarkan lokasi sirkuit memakai Open-Meteo
/// (gratis, tanpa API key). OpenF1 hanya mencatat cuaca setelah sesi
/// berjalan, sehingga prakiraan untuk sesi mendatang diambil dari sini.
class WeatherService {
  static const String forecastUrl = 'https://api.open-meteo.com/v1/forecast';
  static const String geocodeUrl = 'https://geocoding-api.open-meteo.com/v1/search';

  /// Open-Meteo menyediakan prakiraan maksimal 16 hari ke depan.
  static const int maxForecastDays = 15;
  static const Duration _cacheTtl = Duration(minutes: 30);

  final http.Client _client;
  final DateTime Function() _now;
  final Map<String, (DateTime, Object)> _cache = {};

  WeatherService({http.Client? client, DateTime Function()? now})
      : _client = client ?? http.Client(),
        _now = now ?? DateTime.now;

  static String _date(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final key = uri.toString();
    final cached = _cache[key];
    if (cached != null && _now().difference(cached.$1) < _cacheTtl) {
      return cached.$2 as Map<String, dynamic>;
    }
    http.Response res;
    try {
      res = await _client
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const WeatherException('Layanan cuaca terlalu lama merespons.');
    } catch (_) {
      throw const WeatherException('Tidak dapat terhubung ke layanan cuaca.');
    }
    if (res.statusCode != 200) {
      throw WeatherException('Layanan cuaca HTTP ${res.statusCode}');
    }
    final dynamic parsed;
    try {
      parsed = jsonDecode(res.body);
    } catch (_) {
      throw const WeatherException('Respons cuaca tidak dapat dibaca.');
    }
    if (parsed is! Map<String, dynamic>) {
      throw const WeatherException('Format data cuaca tidak dikenali.');
    }
    _cache[key] = (_now(), parsed);
    return parsed;
  }

  /// Apakah rentang tanggal masih dalam jangkauan prakiraan.
  bool canForecast(DateTime startUtc, DateTime endUtc) {
    final today = _now().toUtc();
    return !endUtc.isBefore(today.subtract(const Duration(days: 1))) &&
        !startUtc.isAfter(today.add(const Duration(days: maxForecastDays)));
  }

  /// Koordinat sirkuit: tabel referensi, lalu geocoding nama lokasi.
  Future<GeoPoint> locate({required int circuitKey, required String location, required String country}) async {
    final known = circuitPoints[circuitKey];
    if (known != null) return GeoPoint(known.latitude, known.longitude, known.name);
    for (final name in [location, country]) {
      if (name.trim().isEmpty || name == '-') continue;
      final hit = await geocode(name);
      if (hit != null) return hit;
    }
    throw const WeatherException('Lokasi sirkuit tidak ditemukan.');
  }

  Future<GeoPoint?> geocode(String name) async {
    final uri = Uri.parse(geocodeUrl).replace(queryParameters: {
      'name': name,
      'count': '1',
      'language': 'id',
      'format': 'json',
    });
    final json = await _getJson(uri);
    final results = json['results'];
    if (results is! List || results.isEmpty) return null;
    final first = Map<String, dynamic>.from(results.first);
    final lat = (first['latitude'] as num?)?.toDouble();
    final lon = (first['longitude'] as num?)?.toDouble();
    if (lat == null || lon == null) return null;
    return GeoPoint(lat, lon, first['name']?.toString() ?? name);
  }

  /// Prakiraan per jam (UTC) pada koordinat tertentu.
  Future<List<ForecastHour>> hourlyForecast({
    required double latitude,
    required double longitude,
    required DateTime startUtc,
    required DateTime endUtc,
  }) async {
    final today = _now().toUtc();
    var start = startUtc.toUtc();
    var end = endUtc.toUtc();
    final minStart = today.subtract(const Duration(days: 1));
    final maxEnd = today.add(const Duration(days: maxForecastDays));
    if (start.isBefore(minStart)) start = minStart;
    if (end.isAfter(maxEnd)) end = maxEnd;
    if (start.isAfter(end)) return const [];

    final uri = Uri.parse(forecastUrl).replace(queryParameters: {
      'latitude': latitude.toStringAsFixed(4),
      'longitude': longitude.toStringAsFixed(4),
      'hourly': 'temperature_2m,precipitation_probability,weather_code,'
          'wind_speed_10m,relative_humidity_2m,cloud_cover',
      'timezone': 'UTC',
      'start_date': _date(start),
      'end_date': _date(end),
    });
    return parseOpenMeteoHourly(await _getJson(uri));
  }

  /// Prakiraan untuk satu akhir pekan Grand Prix.
  Future<List<ForecastHour>> meetingForecast(Meeting meeting) async {
    final point = await locate(
      circuitKey: meeting.circuitKey,
      location: meeting.location,
      country: meeting.countryName,
    );
    return hourlyForecast(
      latitude: point.latitude,
      longitude: point.longitude,
      startUtc: meeting.dateStart,
      endUtc: meeting.dateEnd,
    );
  }
}

final weatherService = WeatherService();

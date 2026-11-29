import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../core/app_settings.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../models/weather_models.dart';
import 'schedule_repository.dart';

/// Data pengingat yang disimpan agar dapat dijadwalkan ulang tanpa internet
/// (mis. saat pengguna mengubah waktu pengingat).
class ReminderEntry {
  final int sessionKey, meetingKey;
  final String sessionName, meetingName, circuit, category;
  final DateTime startUtc, endUtc;
  final String? forecast;

  const ReminderEntry({
    required this.sessionKey,
    required this.meetingKey,
    required this.sessionName,
    required this.meetingName,
    required this.circuit,
    required this.category,
    required this.startUtc,
    required this.endUtc,
    this.forecast,
  });

  factory ReminderEntry.fromScheduled(ScheduledSession s, {String? forecast}) => ReminderEntry(
        sessionKey: s.session.sessionKey,
        meetingKey: s.meeting.meetingKey,
        sessionName: s.session.name,
        meetingName: s.meeting.name,
        circuit: s.meeting.circuitShortName,
        category: s.session.category,
        startUtc: s.session.dateStart.toUtc(),
        endUtc: s.session.dateEnd.toUtc(),
        forecast: forecast,
      );

  Map<String, dynamic> toJson() => {
        'session_key': sessionKey,
        'meeting_key': meetingKey,
        'session_name': sessionName,
        'meeting_name': meetingName,
        'circuit': circuit,
        'category': category,
        'start': startUtc.toIso8601String(),
        'end': endUtc.toIso8601String(),
        if (forecast != null) 'forecast': forecast,
      };

  factory ReminderEntry.fromJson(Map<String, dynamic> j) => ReminderEntry(
        sessionKey: j['session_key'] ?? 0,
        meetingKey: j['meeting_key'] ?? 0,
        sessionName: j['session_name'] ?? 'Sesi',
        meetingName: j['meeting_name'] ?? 'Grand Prix',
        circuit: j['circuit'] ?? '-',
        category: j['category'] ?? SessionCategory.race,
        startUtc: DateTime.tryParse(j['start'] ?? '')?.toUtc() ?? DateTime.utc(2000),
        endUtc: DateTime.tryParse(j['end'] ?? '')?.toUtc() ?? DateTime.utc(2000),
        forecast: j['forecast'],
      );
}

/// UAS: notifikasi lokal untuk pengingat sesi, hasil Race, dan peringatan cuaca.
class ReminderService {
  static const _kEntries = 'reminder_entries_v1';
  static const _kOptOut = 'reminder_opt_out_v1';
  static const _kWeatherSent = 'weather_alert_sent_v1';
  static const int resultIdOffset = 1000000;
  static const int weatherIdOffset = 2000000;
  static const int testId = 3000000;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  final Set<int> _optOut = {};

  /// Pengingat aktif, key = session_key.
  final ValueNotifier<Map<int, ReminderEntry>> entries = ValueNotifier({});

  bool get isReady => _ready;

  // ---------------------------------------------------------------------------
  // Fungsi murni (diuji unit test)
  // ---------------------------------------------------------------------------

  static DateTime reminderTime(DateTime startUtc, int leadMinutes) =>
      startUtc.toUtc().subtract(Duration(minutes: leadMinutes));

  static int resultId(int sessionKey) => resultIdOffset + sessionKey;
  static int weatherId(int meetingKey) => weatherIdOffset + meetingKey;

  static String reminderTitle(ReminderEntry e, int lead) =>
      '🏁 ${e.sessionName} dimulai $lead menit lagi';

  static String reminderBody(ReminderEntry e) {
    final when = '${clockText(e.startUtc)} ${zoneLabel(e.startUtc)}';
    final weather = e.forecast == null ? '' : '\nPrakiraan cuaca: ${e.forecast}';
    return '${e.meetingName} · ${e.circuit} · $when$weather';
  }

  // ---------------------------------------------------------------------------
  // Inisialisasi & izin
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    await _loadState();
    try {
      tzdata.initializeTimeZones();
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (r) => _openFromPayload(r.payload),
      );
      final launch = await _plugin.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _openFromPayload(launch!.notificationResponse?.payload);
      }
      _ready = true;
      await purgeExpired();
    } catch (e) {
      debugPrint('Notifikasi tidak tersedia: $e');
      _ready = false;
    }
  }

  void _openFromPayload(String? payload) {
    ShellNav.index.value = payload == 'home' ? ShellTab.home : ShellTab.schedule;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  /// Meminta izin notifikasi (Android 13+). Mengembalikan `true` bila diizinkan.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    try {
      final granted = await _android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> notificationsEnabled() async {
    if (!_ready) return false;
    try {
      return await _android?.areNotificationsEnabled() ?? true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canScheduleExact() async {
    if (!_ready) return false;
    try {
      return await _android?.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> requestExactAlarms() async {
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (_) {}
  }

  Future<void> openSystemSettings() async {
    try {
      await _plugin.openAppNotificationSettings();
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // Detail notifikasi
  // ---------------------------------------------------------------------------

  static NotificationDetails _details(String channelId, String channelName, String desc, String body) =>
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: desc,
          importance: Importance.high,
          priority: Priority.high,
          color: const Color(0xFFE10600),
          styleInformation: BigTextStyleInformation(body),
        ),
      );

  static NotificationDetails _sessionDetails(String body) => _details(
      'session_reminder', 'Pengingat Sesi F1', 'Pengingat sebelum sesi latihan, kualifikasi, sprint, dan race dimulai.', body);
  static NotificationDetails _resultDetails(String body) =>
      _details('race_result', 'Hasil Race', 'Pemberitahuan ketika hasil race sudah dapat dilihat.', body);
  static NotificationDetails _weatherDetails(String body) => _details(
      'weather_alert', 'Peringatan Cuaca Sirkuit', 'Peringatan hujan, panas, angin, atau badai di lokasi sirkuit.', body);

  Future<AndroidScheduleMode> _mode() async => await canScheduleExact()
      ? AndroidScheduleMode.exactAllowWhileIdle
      : AndroidScheduleMode.inexactAllowWhileIdle;

  // ---------------------------------------------------------------------------
  // Pengingat sesi
  // ---------------------------------------------------------------------------

  bool isScheduled(int sessionKey) => entries.value.containsKey(sessionKey);

  Future<void> _schedule(ReminderEntry e) async {
    if (!_ready) return;
    final lead = AppSettings.reminderLead.value;
    final at = reminderTime(e.startUtc, lead);
    final now = DateTime.now().toUtc();
    final mode = await _mode();
    if (at.isAfter(now.add(const Duration(seconds: 5)))) {
      final body = reminderBody(e);
      await _plugin.zonedSchedule(
        id: e.sessionKey,
        scheduledDate: tz.TZDateTime.from(at, tz.UTC),
        notificationDetails: _sessionDetails(body),
        androidScheduleMode: mode,
        title: reminderTitle(e, lead),
        body: body,
        payload: 'schedule',
      );
    }
    if (e.category == SessionCategory.race || e.category == SessionCategory.sprint) {
      final resultAt = e.endUtc.add(const Duration(minutes: 20));
      if (resultAt.isAfter(now)) {
        final body = '${e.meetingName} telah selesai. Buka F1 HISTORY untuk melihat podium dan klasemen terbaru.';
        await _plugin.zonedSchedule(
          id: resultId(e.sessionKey),
          scheduledDate: tz.TZDateTime.from(resultAt, tz.UTC),
          notificationDetails: _resultDetails(body),
          androidScheduleMode: mode,
          title: '🏆 Hasil ${e.sessionName} sudah tersedia',
          body: body,
          payload: 'home',
        );
      }
    }
  }

  Future<void> _cancel(int sessionKey) async {
    if (!_ready) return;
    await _plugin.cancel(id: sessionKey);
    await _plugin.cancel(id: resultId(sessionKey));
  }

  Future<void> add(ReminderEntry e) async {
    _optOut.remove(e.sessionKey);
    entries.value = {...entries.value, e.sessionKey: e};
    await _saveState();
    await _schedule(e);
  }

  Future<void> remove(int sessionKey, {bool optOut = true}) async {
    if (optOut) _optOut.add(sessionKey);
    entries.value = Map.of(entries.value)..remove(sessionKey);
    await _saveState();
    await _cancel(sessionKey);
  }

  Future<void> clearAll() async {
    _optOut.addAll(entries.value.keys);
    entries.value = {};
    await _saveState();
    if (_ready) await _plugin.cancelAll();
  }

  /// Jadwalkan ulang semua pengingat (mis. setelah waktu pengingat diubah).
  Future<void> rescheduleAll() async {
    for (final e in entries.value.values) {
      await _cancel(e.sessionKey);
      await _schedule(e);
    }
  }

  /// Hapus pengingat untuk sesi yang sudah lewat.
  Future<void> purgeExpired() async {
    final now = DateTime.now().toUtc();
    final expired = entries.value.values
        .where((e) => !e.endUtc.add(const Duration(hours: 1)).isAfter(now))
        .map((e) => e.sessionKey)
        .toList();
    if (expired.isEmpty) return;
    entries.value = Map.of(entries.value)..removeWhere((k, _) => expired.contains(k));
    await _saveState();
  }

  /// Pengingat otomatis berdasarkan kategori sesi yang dipilih di pengaturan.
  /// Sesi yang pernah dimatikan manual tidak diaktifkan ulang.
  Future<int> syncAuto(List<ScheduledSession> upcoming,
      {Map<int, String> forecasts = const {}}) async {
    if (!AppSettings.reminderEnabled.value) return 0;
    final types = AppSettings.autoTypes.value;
    var added = 0;
    for (final s in upcoming) {
      final key = s.session.sessionKey;
      if (!types.contains(s.session.category)) continue;
      if (_optOut.contains(key) || isScheduled(key)) continue;
      if (!s.session.dateStart.isAfter(DateTime.now().toUtc())) continue;
      await add(ReminderEntry.fromScheduled(s, forecast: forecasts[key]));
      added++;
    }
    return added;
  }

  // ---------------------------------------------------------------------------
  // Notifikasi langsung
  // ---------------------------------------------------------------------------

  Future<void> showTest() async {
    if (!_ready) return;
    const body = 'Notifikasi F1 HISTORY aktif. Kamu akan diingatkan sebelum sesi dimulai.';
    await _plugin.show(
      id: testId,
      title: '✅ Pengingat F1 HISTORY aktif',
      body: body,
      notificationDetails: _sessionDetails(body),
      payload: 'schedule',
    );
  }

  Future<void> showTestWeatherAlert() async {
    if (!_ready) return;
    const body =
        'Simulasi peringatan cuaca sirkuit: Potensi hujan 75% & suhu lintasan panas. Tim dapat menyiapkan strategi ban basah.';
    await _plugin.show(
      id: testId + 1,
      title: '⛈️ Tes Peringatan Cuaca F1 HISTORY',
      body: body,
      notificationDetails: _weatherDetails(body),
      payload: 'schedule',
    );
  }

  /// Peringatan cuaca satu kali per Grand Prix (hujan / panas / angin / badai).
  Future<bool> maybeWeatherAlert({
    required int meetingKey,
    required String meetingName,
    required String sessionName,
    required List<WeatherAlert> alerts,
  }) async {
    if (!_ready || !AppSettings.weatherAlerts.value) return false;
    final important = alerts.where((a) => a.level != AlertLevel.info).toList();
    if (important.isEmpty) return false;
    final p = await SharedPreferences.getInstance();
    final sent = p.getStringList(_kWeatherSent) ?? [];
    final tag = '$meetingKey';
    if (sent.contains(tag)) return false;
    final body = '$sessionName: ${important.map((a) => a.title).join(' · ')}\n${important.first.message}';
    await _plugin.show(
      id: weatherId(meetingKey),
      title: '⛈️ Peringatan cuaca $meetingName',
      body: body,
      notificationDetails: _weatherDetails(body),
      payload: 'schedule',
    );
    await p.setStringList(_kWeatherSent, [...sent.take(30), tag]);
    return true;
  }

  // ---------------------------------------------------------------------------
  // Persistensi
  // ---------------------------------------------------------------------------

  Future<void> _loadState() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_kEntries);
      if (raw != null) {
        final list = (jsonDecode(raw) as List)
            .map((e) => ReminderEntry.fromJson(Map<String, dynamic>.from(e)));
        entries.value = {for (final e in list) e.sessionKey: e};
      }
      _optOut
        ..clear()
        ..addAll((p.getStringList(_kOptOut) ?? []).map(int.tryParse).whereType<int>());
    } catch (_) {}
  }

  Future<void> _saveState() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kEntries, jsonEncode(entries.value.values.map((e) => e.toJson()).toList()));
    await p.setStringList(_kOptOut, _optOut.map((e) => '$e').toList());
  }
}

final reminders = ReminderService();

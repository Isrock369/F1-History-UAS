import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'session_category.dart';

export 'session_category.dart';

/// Mode zona waktu untuk menampilkan jadwal.
///
/// Pada UTS seluruh waktu dipaksa ke WIB. Pada UAS waktu mengikuti lokasi
/// (zona waktu perangkat) secara otomatis, atau dapat dipilih manual.
enum TimeZoneMode { device, wib, wita, wit }

extension TimeZoneModeX on TimeZoneMode {
  String get label => switch (this) {
        TimeZoneMode.device => 'Otomatis (lokasi perangkat)',
        TimeZoneMode.wib => 'WIB · GMT+7',
        TimeZoneMode.wita => 'WITA · GMT+8',
        TimeZoneMode.wit => 'WIT · GMT+9',
      };

  /// Offset tetap; `null` berarti mengikuti perangkat.
  Duration? get fixedOffset => switch (this) {
        TimeZoneMode.device => null,
        TimeZoneMode.wib => const Duration(hours: 7),
        TimeZoneMode.wita => const Duration(hours: 8),
        TimeZoneMode.wit => const Duration(hours: 9),
      };
}

class UserLocation {
  final double latitude, longitude;
  final DateTime detectedAt;
  const UserLocation(this.latitude, this.longitude, this.detectedAt);
}

/// Pengaturan UAS yang disimpan di SharedPreferences.
class AppSettings {
  static const _kTimeZone = 'tz_mode';
  static const _kReminderEnabled = 'reminder_enabled';
  static const _kReminderLead = 'reminder_lead';
  static const _kAutoTypes = 'reminder_auto_types';
  static const _kWeatherAlerts = 'weather_alerts';
  static const _kLat = 'user_lat';
  static const _kLon = 'user_lon';
  static const _kLocAt = 'user_loc_at';

  static const List<int> leadOptions = [5, 15, 30, 60];

  static final ValueNotifier<TimeZoneMode> timeZoneMode = ValueNotifier(TimeZoneMode.device);
  static final ValueNotifier<bool> reminderEnabled = ValueNotifier(false);
  static final ValueNotifier<int> reminderLead = ValueNotifier(15);
  static final ValueNotifier<Set<String>> autoTypes =
      ValueNotifier({SessionCategory.race, SessionCategory.qualifying});
  static final ValueNotifier<bool> weatherAlerts = ValueNotifier(true);
  static final ValueNotifier<UserLocation?> userLocation = ValueNotifier(null);

  /// ID zona waktu perangkat, mis. `Asia/Jakarta`. Diisi saat bootstrap.
  static String deviceTimeZoneId = '';

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final tz = p.getString(_kTimeZone);
    timeZoneMode.value = TimeZoneMode.values.firstWhere(
      (m) => m.name == tz,
      orElse: () => TimeZoneMode.device,
    );
    reminderEnabled.value = p.getBool(_kReminderEnabled) ?? false;
    final lead = p.getInt(_kReminderLead) ?? 15;
    reminderLead.value = leadOptions.contains(lead) ? lead : 15;
    final types = p.getStringList(_kAutoTypes);
    if (types != null) autoTypes.value = types.toSet();
    weatherAlerts.value = p.getBool(_kWeatherAlerts) ?? true;
    final lat = p.getDouble(_kLat), lon = p.getDouble(_kLon);
    if (lat != null && lon != null) {
      userLocation.value = UserLocation(
        lat,
        lon,
        DateTime.tryParse(p.getString(_kLocAt) ?? '') ?? DateTime.now(),
      );
    }
  }

  static Future<void> setTimeZoneMode(TimeZoneMode mode) async {
    timeZoneMode.value = mode;
    (await SharedPreferences.getInstance()).setString(_kTimeZone, mode.name);
  }

  static Future<void> setReminderEnabled(bool value) async {
    reminderEnabled.value = value;
    (await SharedPreferences.getInstance()).setBool(_kReminderEnabled, value);
  }

  static Future<void> setReminderLead(int minutes) async {
    reminderLead.value = minutes;
    (await SharedPreferences.getInstance()).setInt(_kReminderLead, minutes);
  }

  static Future<void> setAutoTypes(Set<String> types) async {
    autoTypes.value = Set.unmodifiable(types);
    (await SharedPreferences.getInstance()).setStringList(_kAutoTypes, types.toList());
  }

  static Future<void> setWeatherAlerts(bool value) async {
    weatherAlerts.value = value;
    (await SharedPreferences.getInstance()).setBool(_kWeatherAlerts, value);
  }

  static Future<void> setUserLocation(UserLocation? value) async {
    userLocation.value = value;
    final p = await SharedPreferences.getInstance();
    if (value == null) {
      await p.remove(_kLat);
      await p.remove(_kLon);
      await p.remove(_kLocAt);
    } else {
      await p.setDouble(_kLat, value.latitude);
      await p.setDouble(_kLon, value.longitude);
      await p.setString(_kLocAt, value.detectedAt.toIso8601String());
    }
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';

import '../core/app_settings.dart';

enum LocationStatus { success, serviceDisabled, denied, deniedForever, error }

class LocationDetectResult {
  final LocationStatus status;
  final UserLocation? location;
  final String message;

  const LocationDetectResult({
    required this.status,
    required this.message,
    this.location,
  });

  bool get ok => status == LocationStatus.success && location != null;
}

/// UAS: deteksi zona waktu perangkat dan lokasi pengguna secara dinamis
/// untuk menyesuaikan jadwal sesi serta menghitung jarak ke sirkuit F1.
class LocationService {
  /// Mengambil ID zona waktu perangkat (mis. `Asia/Jakarta`).
  Future<String> initTimezone() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      AppSettings.deviceTimeZoneId = info.identifier;
      return info.identifier;
    } catch (e) {
      debugPrint('Zona waktu perangkat fallback ke DateTime.local: $e');
      AppSettings.deviceTimeZoneId = DateTime.now().timeZoneName;
      return AppSettings.deviceTimeZoneId;
    }
  }

  /// Mendeteksi koordinat lokasi pengguna (dengan izin runtime Android).
  Future<LocationDetectResult> detectCurrentLocation() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        return const LocationDetectResult(
          status: LocationStatus.serviceDisabled,
          message: 'Layanan lokasi (GPS) pada perangkat belum aktif.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationDetectResult(
            status: LocationStatus.denied,
            message: 'Izin lokasi ditolak. Aktifkan untuk menghitung jarak ke sirkuit.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationDetectResult(
          status: LocationStatus.deniedForever,
          message: 'Izin lokasi ditolak permanen. Ubah melalui pengaturan aplikasi.',
        );
      }

      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } catch (_) {
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos == null) {
        return const LocationDetectResult(
          status: LocationStatus.error,
          message: 'Gagal mendapatkan posisi saat ini. Coba lagi di area terbuka.',
        );
      }

      final detected = UserLocation(pos.latitude, pos.longitude, DateTime.now());
      await AppSettings.setUserLocation(detected);
      return LocationDetectResult(
        status: LocationStatus.success,
        location: detected,
        message: 'Lokasi berhasil diperbarui.',
      );
    } catch (_) {
      return const LocationDetectResult(
        status: LocationStatus.error,
        message: 'Deteksi lokasi tidak tersedia pada perangkat ini.',
      );
    }
  }

  Future<void> openAppSettings() async {
    try {
      await Geolocator.openAppSettings();
    } catch (_) {}
  }

  Future<void> openLocationSettings() async {
    try {
      await Geolocator.openLocationSettings();
    } catch (_) {}
  }
}

final locationService = LocationService();

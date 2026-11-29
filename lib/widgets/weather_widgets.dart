import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/circuits.dart';
import '../core/formatters.dart';
import '../core/theme.dart';
import '../models/weather_models.dart';

IconData weatherKindIcon(WeatherKind kind) => switch (kind) {
      WeatherKind.cerah => Icons.wb_sunny_rounded,
      WeatherKind.berawan => Icons.wb_cloudy_rounded,
      WeatherKind.mendung => Icons.cloud_rounded,
      WeatherKind.kabut => Icons.foggy,
      WeatherKind.gerimis => Icons.grain_rounded,
      WeatherKind.hujan => Icons.water_drop_rounded,
      WeatherKind.badai => Icons.thunderstorm_rounded,
      WeatherKind.salju => Icons.ac_unit_rounded,
    };

Color weatherKindColor(WeatherKind kind) => switch (kind) {
      WeatherKind.cerah => AppColors.gold,
      WeatherKind.berawan => const Color(0xFFFFB74D),
      WeatherKind.mendung => AppColors.muted,
      WeatherKind.kabut => const Color(0xFFB0BEC5),
      WeatherKind.gerimis => const Color(0xFF4DD0E1),
      WeatherKind.hujan => const Color(0xFF42A5F5),
      WeatherKind.badai => const Color(0xFFEF5350),
      WeatherKind.salju => const Color(0xFF81D4FA),
    };

IconData historicalConditionIcon(String condition) => switch (condition) {
      'Hujan' => Icons.water_drop_rounded,
      'Hujan Sesaat' => Icons.grain_rounded,
      'Panas' => Icons.local_fire_department_rounded,
      'Dingin' => Icons.ac_unit_rounded,
      _ => Icons.wb_sunny_rounded,
    };

Color historicalConditionColor(String condition) => switch (condition) {
      'Hujan' => const Color(0xFF42A5F5),
      'Hujan Sesaat' => const Color(0xFF4DD0E1),
      'Panas' => const Color(0xFFFF7043),
      'Dingin' => const Color(0xFF81D4FA),
      _ => AppColors.gold,
    };

Color alertLevelColor(AlertLevel level) => switch (level) {
      AlertLevel.danger => AppColors.red,
      AlertLevel.warning => const Color(0xFFFF9800),
      AlertLevel.info => const Color(0xFF42A5F5),
    };

IconData alertLevelIcon(AlertLevel level) => switch (level) {
      AlertLevel.danger => Icons.warning_amber_rounded,
      AlertLevel.warning => Icons.thunderstorm_outlined,
      AlertLevel.info => Icons.info_outline_rounded,
    };

/// Lencana kecil kondisi cuaca (ikon + label + suhu / peluang hujan).
class WeatherChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const WeatherChip({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  factory WeatherChip.forecast(ForecastHour h) => WeatherChip(
        icon: weatherKindIcon(h.kind),
        color: weatherKindColor(h.kind),
        text: '${h.kind.label} ${h.temperature.round()}°C · ${h.precipitationProbability}%',
      );

  factory WeatherChip.historical(WeatherSummary s) => WeatherChip(
        icon: historicalConditionIcon(s.condition),
        color: historicalConditionColor(s.condition),
        text: '${s.condition} · Udara ${s.airAvg.toStringAsFixed(1)}°C · Trek ${s.trackAvg.toStringAsFixed(1)}°C',
      );

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withValues(alpha: .40)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: AppText.caption(color).copyWith(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
}

/// Kartu peringatan cuaca (hujan, badai, panas, angin kencang).
class WeatherAlertCard extends StatelessWidget {
  final WeatherAlert alert;
  const WeatherAlertCard({super.key, required this.alert});

  @override
  Widget build(BuildContext context) {
    final c = alertLevelColor(alert.level);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.withValues(alpha: .45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(alertLevelIcon(alert.level), color: c, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(alert.title, style: AppText.label(c)),
                const SizedBox(height: 3),
                Text(alert.message, style: AppText.caption(AppColors.text)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Menghitung label jarak dari lokasi pengguna ke sirkuit tertentu (jika GPS aktif).
String? circuitDistanceLabel(UserLocation? userLoc, int circuitKey) {
  if (userLoc == null) return null;
  final point = circuitPoints[circuitKey];
  if (point == null) return null;
  final km = distanceKm(
    userLoc.latitude,
    userLoc.longitude,
    point.latitude,
    point.longitude,
  );
  return '${thousands(km)} km dari lokasimu';
}

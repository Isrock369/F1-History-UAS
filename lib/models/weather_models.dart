import 'openf1_models.dart';

/// Kondisi cuaca yang ditampilkan kepada pengguna (Bahasa Indonesia).
enum WeatherKind { cerah, berawan, mendung, kabut, gerimis, hujan, badai, salju }

extension WeatherKindX on WeatherKind {
  String get label => switch (this) {
        WeatherKind.cerah => 'Cerah',
        WeatherKind.berawan => 'Cerah Berawan',
        WeatherKind.mendung => 'Mendung',
        WeatherKind.kabut => 'Berkabut',
        WeatherKind.gerimis => 'Gerimis',
        WeatherKind.hujan => 'Hujan',
        WeatherKind.badai => 'Badai Petir',
        WeatherKind.salju => 'Salju',
      };

  bool get isWet => this == WeatherKind.gerimis ||
      this == WeatherKind.hujan ||
      this == WeatherKind.badai ||
      this == WeatherKind.salju;
}

/// Kode cuaca WMO dari Open-Meteo → kondisi.
WeatherKind weatherKindFromWmo(int code) {
  if (code == 0) return WeatherKind.cerah;
  if (code <= 2) return WeatherKind.berawan;
  if (code == 3) return WeatherKind.mendung;
  if (code == 45 || code == 48) return WeatherKind.kabut;
  if (code >= 51 && code <= 57) return WeatherKind.gerimis;
  if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return WeatherKind.hujan;
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return WeatherKind.salju;
  if (code >= 95) return WeatherKind.badai;
  return WeatherKind.berawan;
}

/// Satu jam prakiraan Open-Meteo pada koordinat sirkuit.
class ForecastHour {
  final DateTime timeUtc;
  final double temperature, windSpeed, humidity;
  final int precipitationProbability, weatherCode, cloudCover;
  const ForecastHour({
    required this.timeUtc,
    required this.temperature,
    required this.precipitationProbability,
    required this.weatherCode,
    this.windSpeed = 0,
    this.humidity = 0,
    this.cloudCover = 0,
  });

  WeatherKind get kind => weatherKindFromWmo(weatherCode);

  String get shortText => '${kind.label} ${temperature.round()}°C · hujan $precipitationProbability%';
}

/// Parsing blok `hourly` Open-Meteo (array paralel) menjadi daftar jam.
List<ForecastHour> parseOpenMeteoHourly(Map<String, dynamic> json) {
  final hourly = json['hourly'];
  if (hourly is! Map) return const [];
  final times = (hourly['time'] as List?) ?? const [];
  List<dynamic> col(String k) => (hourly[k] as List?) ?? const [];
  final temp = col('temperature_2m');
  final prob = col('precipitation_probability');
  final code = col('weather_code');
  final wind = col('wind_speed_10m');
  final hum = col('relative_humidity_2m');
  final cloud = col('cloud_cover');
  num? at(List<dynamic> l, int i) => i < l.length ? l[i] as num? : null;
  final out = <ForecastHour>[];
  for (var i = 0; i < times.length; i++) {
    final raw = times[i]?.toString() ?? '';
    // Permintaan memakai timezone=UTC, sehingga waktu diperlakukan sebagai UTC.
    final t = DateTime.tryParse(raw.endsWith('Z') ? raw : '${raw}Z');
    if (t == null || at(temp, i) == null) continue;
    out.add(ForecastHour(
      timeUtc: t.toUtc(),
      temperature: at(temp, i)!.toDouble(),
      precipitationProbability: (at(prob, i) ?? 0).round(),
      weatherCode: (at(code, i) ?? 0).round(),
      windSpeed: (at(wind, i) ?? 0).toDouble(),
      humidity: (at(hum, i) ?? 0).toDouble(),
      cloudCover: (at(cloud, i) ?? 0).round(),
    ));
  }
  return out;
}

/// Jam prakiraan yang paling dekat dengan waktu tertentu.
ForecastHour? forecastAt(List<ForecastHour> hours, DateTime when) {
  if (hours.isEmpty) return null;
  final target = when.toUtc();
  ForecastHour best = hours.first;
  var bestDiff = best.timeUtc.difference(target).abs();
  for (final h in hours) {
    final diff = h.timeUtc.difference(target).abs();
    if (diff < bestDiff) {
      best = h;
      bestDiff = diff;
    }
  }
  return bestDiff <= const Duration(hours: 2) ? best : null;
}

/// Tingkat peringatan untuk notifikasi cuaca.
enum AlertLevel { info, warning, danger }

class WeatherAlert {
  final AlertLevel level;
  final String title, message;
  const WeatherAlert(this.level, this.title, this.message);
}

/// Aturan peringatan cuaca balapan (hujan, panas, angin, badai).
List<WeatherAlert> assessForecast(ForecastHour h) {
  final alerts = <WeatherAlert>[];
  if (h.kind == WeatherKind.badai) {
    alerts.add(const WeatherAlert(AlertLevel.danger, 'Badai petir',
        'Potensi badai petir. Sesi dapat ditunda atau dihentikan (bendera merah).'));
  }
  if (h.precipitationProbability >= 60 || h.kind.isWet) {
    alerts.add(WeatherAlert(AlertLevel.warning, 'Potensi hujan ${h.precipitationProbability}%',
        'Kemungkinan lintasan basah — tim bisa memakai ban intermediate/wet.'));
  } else if (h.precipitationProbability >= 30) {
    alerts.add(WeatherAlert(AlertLevel.info, 'Peluang hujan ${h.precipitationProbability}%',
        'Langit ${h.kind.label.toLowerCase()}, pantau perubahan cuaca menjelang sesi.'));
  }
  if (h.temperature >= 33) {
    alerts.add(WeatherAlert(AlertLevel.warning, 'Cuaca panas ${h.temperature.round()}°C',
        'Suhu tinggi meningkatkan degradasi ban dan beban fisik pembalap.'));
  } else if (h.temperature <= 10) {
    alerts.add(WeatherAlert(AlertLevel.info, 'Cuaca dingin ${h.temperature.round()}°C',
        'Ban lebih sulit mencapai suhu kerja ideal.'));
  }
  if (h.windSpeed >= 30) {
    alerts.add(WeatherAlert(AlertLevel.warning, 'Angin kencang ${h.windSpeed.round()} km/j',
        'Angin dapat mengganggu stabilitas mobil saat pengereman.'));
  }
  return alerts;
}

/// Ringkasan cuaca sesi historis dari sampel OpenF1.
class WeatherSummary {
  final int samples, rainSamples;
  final double airAvg, airMin, airMax;
  final double trackAvg, trackMax;
  final double humidityAvg, windAvg, windMax, pressureAvg;
  const WeatherSummary({
    required this.samples,
    required this.rainSamples,
    required this.airAvg,
    required this.airMin,
    required this.airMax,
    required this.trackAvg,
    required this.trackMax,
    required this.humidityAvg,
    required this.windAvg,
    required this.windMax,
    required this.pressureAvg,
  });

  static WeatherSummary? fromSamples(List<WeatherSample> list) {
    if (list.isEmpty) return null;
    double avg(double Function(WeatherSample) f) =>
        list.map(f).reduce((a, b) => a + b) / list.length;
    double maxOf(double Function(WeatherSample) f) => list.map(f).reduce((a, b) => a > b ? a : b);
    double minOf(double Function(WeatherSample) f) => list.map(f).reduce((a, b) => a < b ? a : b);
    return WeatherSummary(
      samples: list.length,
      rainSamples: list.where((s) => s.rainfall).length,
      airAvg: avg((s) => s.airTemperature),
      airMin: minOf((s) => s.airTemperature),
      airMax: maxOf((s) => s.airTemperature),
      trackAvg: avg((s) => s.trackTemperature),
      trackMax: maxOf((s) => s.trackTemperature),
      humidityAvg: avg((s) => s.humidity),
      windAvg: avg((s) => s.windSpeed),
      windMax: maxOf((s) => s.windSpeed),
      pressureAvg: avg((s) => s.pressure),
    );
  }

  double get rainRatio => samples == 0 ? 0 : rainSamples / samples;

  /// Klasifikasi kondisi lintasan: Hujan / Gerimis / Panas / Dingin / Kering.
  String get condition {
    if (rainRatio >= .3) return 'Hujan';
    if (rainSamples > 0) return 'Hujan Sesaat';
    if (airAvg >= 30 || trackAvg >= 45) return 'Panas';
    if (airAvg <= 15) return 'Dingin';
    return 'Kering';
  }

  String get description => switch (condition) {
        'Hujan' => 'Lintasan basah pada sebagian besar sesi.',
        'Hujan Sesaat' => 'Hujan sempat turun, kondisi lintasan berubah-ubah.',
        'Panas' => 'Lintasan panas, degradasi ban cenderung tinggi.',
        'Dingin' => 'Udara dingin, ban sulit mencapai suhu kerja.',
        _ => 'Lintasan kering dengan suhu normal.',
      };
}

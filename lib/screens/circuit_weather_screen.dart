import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../models/openf1_models.dart';
import '../models/weather_models.dart';
import '../services/openf1_service.dart';
import '../services/reminder_service.dart';
import '../services/weather_service.dart';
import '../widgets/f1_widgets.dart';
import '../widgets/weather_widgets.dart';

enum _WeatherMode { historical, weekendForecast, currentCircuit }

class _CircuitWeatherData {
  final _WeatherMode mode;
  final GeoPoint? point;
  final List<Session> sessions;
  final List<WeatherSample> historicalSamples;
  final List<ForecastHour> forecastHours;

  const _CircuitWeatherData({
    required this.mode,
    required this.point,
    required this.sessions,
    this.historicalSamples = const [],
    this.forecastHours = const [],
  });
}

/// UAS: halaman Cuaca & Kondisi Sirkuit berbasis lokasi sirkuit.
/// - Grand Prix yang sudah selesai: cuaca telemetri aktual dari OpenF1 (`/weather`).
/// - Grand Prix mendatang (≤ 15 hari): prakiraan per jam Open-Meteo + peringatan cuaca.
/// - Grand Prix > 15 hari: kondisi cuaca sirkuit saat ini (24 jam) dari Open-Meteo.
class CircuitWeatherScreen extends StatefulWidget {
  final Meeting meeting;
  final int round, total;
  final int navIndex;

  const CircuitWeatherScreen({
    super.key,
    required this.meeting,
    required this.round,
    required this.total,
    this.navIndex = ShellTab.grandPrix,
  });

  @override
  State<CircuitWeatherScreen> createState() => _CircuitWeatherScreenState();
}

class _CircuitWeatherScreenState extends State<CircuitWeatherScreen> {
  late Future<_CircuitWeatherData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
    AppSettings.timeZoneMode.addListener(_refreshUi);
    AppSettings.userLocation.addListener(_refreshUi);
  }

  @override
  void dispose() {
    AppSettings.timeZoneMode.removeListener(_refreshUi);
    AppSettings.userLocation.removeListener(_refreshUi);
    super.dispose();
  }

  void _refreshUi() {
    if (mounted) setState(() {});
  }

  Future<_CircuitWeatherData> _load() async {
    final m = widget.meeting;
    GeoPoint? point;
    try {
      point = await weatherService.locate(
        circuitKey: m.circuitKey,
        location: m.location,
        country: m.countryName,
      );
    } catch (_) {}

    List<Session> sessions = const [];
    try {
      sessions = await openF1.sessions(m.meetingKey);
    } catch (_) {}

    if (m.isPast()) {
      final samples = await openF1.meetingWeather(m.meetingKey);
      return _CircuitWeatherData(
        mode: _WeatherMode.historical,
        point: point,
        sessions: sessions,
        historicalSamples: samples,
      );
    }

    if (point == null) {
      throw const WeatherException('Koordinat sirkuit tidak ditemukan untuk prakiraan cuaca.');
    }

    if (weatherService.canForecast(m.dateStart, m.dateEnd)) {
      final hours = await weatherService.hourlyForecast(
        latitude: point.latitude,
        longitude: point.longitude,
        startUtc: m.dateStart,
        endUtc: m.dateEnd,
      );
      return _CircuitWeatherData(
        mode: _WeatherMode.weekendForecast,
        point: point,
        sessions: sessions,
        forecastHours: hours,
      );
    }

    final now = DateTime.now().toUtc();
    final hours = await weatherService.hourlyForecast(
      latitude: point.latitude,
      longitude: point.longitude,
      startUtc: now,
      endUtc: now.add(const Duration(hours: 24)),
    );
    return _CircuitWeatherData(
      mode: _WeatherMode.currentCircuit,
      point: point,
      sessions: sessions,
      forecastHours: hours,
    );
  }

  Future<void> _sendAlertDemo(List<WeatherAlert> alerts, String sessionName) async {
    final ok = await reminders.requestPermission();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surface2,
          content: Text('Izin notifikasi belum diberikan.', style: AppText.body()),
        ),
      );
      return;
    }
    if (alerts.any((a) => a.level != AlertLevel.info)) {
      await reminders.maybeWeatherAlert(
        meetingKey: widget.meeting.meetingKey,
        meetingName: widget.meeting.name,
        sessionName: sessionName,
        alerts: alerts,
      );
    }
    await reminders.showTestWeatherAlert();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.surface2,
        content: Text('Notifikasi peringatan cuaca telah dikirim.', style: AppText.body()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userLoc = AppSettings.userLocation.value;
    final dist = circuitDistanceLabel(userLoc, widget.meeting.circuitKey);
    return Scaffold(
      bottomNavigationBar: AppBottomNav(active: widget.navIndex, nested: true),
      body: SafeArea(
        child: Column(
          children: [
            const ScreenBackHeader('Cuaca & Kondisi Sirkuit'),
            Expanded(
              child: FutureBuilder<_CircuitWeatherData>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const LoadingState('Memuat data cuaca sirkuit...');
                  }
                  if (snapshot.hasError) {
                    return ErrorState(
                      error: snapshot.error,
                      onRetry: () => setState(() => _future = _load()),
                    );
                  }

                  final data = snapshot.data!;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      EventContextCard(
                        meeting: widget.meeting,
                        round: widget.round,
                        total: widget.total,
                      ),
                      const SizedBox(height: 12),
                      _LocationMetaCard(
                        meeting: widget.meeting,
                        point: data.point,
                        distanceLabel: dist,
                        mode: data.mode,
                      ),
                      const SizedBox(height: 16),
                      if (data.mode == _WeatherMode.historical)
                        _HistoricalWeatherBody(
                          meeting: widget.meeting,
                          sessions: data.sessions,
                          samples: data.historicalSamples,
                        )
                      else
                        _ForecastWeatherBody(
                          meeting: widget.meeting,
                          mode: data.mode,
                          sessions: data.sessions,
                          hours: data.forecastHours,
                          onNotifyAlert: _sendAlertDemo,
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationMetaCard extends StatelessWidget {
  final Meeting meeting;
  final GeoPoint? point;
  final String? distanceLabel;
  final _WeatherMode mode;
  const _LocationMetaCard({
    required this.meeting,
    required this.point,
    required this.distanceLabel,
    required this.mode,
  });

  @override
  Widget build(BuildContext context) {
    final source = mode == _WeatherMode.historical
        ? 'Telemetri Cuaca Sirkuit (Historis)'
        : mode == _WeatherMode.weekendForecast
            ? 'Prakiraan Cuaca Akhir Pekan Sirkuit'
            : 'Cuaca Sirkuit Saat Ini (Live)';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: f1Card(radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, color: AppColors.red, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${meeting.circuitShortName} · ${meeting.location}, ${meeting.countryName}',
                  style: AppText.label(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(source, style: AppText.caption(const Color(0xFF42A5F5))),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Zona sirkuit: ${offsetLabel(meeting.gmtOffset)}',
                style: AppText.caption(),
              ),
              if (point != null)
                Text(
                  'Koordinat: ${point!.latitude.toStringAsFixed(2)}, ${point!.longitude.toStringAsFixed(2)}',
                  style: AppText.caption(),
                ),
              if (distanceLabel != null)
                Text(distanceLabel!, style: AppText.caption(AppColors.text)),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoricalWeatherBody extends StatelessWidget {
  final Meeting meeting;
  final List<Session> sessions;
  final List<WeatherSample> samples;
  const _HistoricalWeatherBody({
    required this.meeting,
    required this.sessions,
    required this.samples,
  });

  @override
  Widget build(BuildContext context) {
    final overall = WeatherSummary.fromSamples(samples);
    if (overall == null) {
      return const EmptyState('Data cuaca historis untuk Grand Prix ini belum tersedia.');
    }

    final bySession = <int, List<WeatherSample>>{};
    for (final s in samples) {
      bySession.putIfAbsent(s.sessionKey, () => []).add(s);
    }

    final condColor = historicalConditionColor(overall.condition);
    final condIcon = historicalConditionIcon(overall.condition);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: condColor.withValues(alpha: .45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: condColor.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(condIcon, color: condColor, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('KONDISI AKHIR PEKAN', style: AppText.overline(condColor)),
                        const SizedBox(height: 2),
                        Text(overall.condition, style: AppText.titleMedium()),
                        const SizedBox(height: 2),
                        Text(overall.description, style: AppText.caption()),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _MetricTile('SUHU UDARA', '${overall.airAvg.toStringAsFixed(1)}°C',
                      '${overall.airMin.toStringAsFixed(0)}°–${overall.airMax.toStringAsFixed(0)}°C'),
                  const SizedBox(width: 8),
                  _MetricTile('SUHU LINTASAN', '${overall.trackAvg.toStringAsFixed(1)}°C',
                      'Maks ${overall.trackMax.toStringAsFixed(1)}°C'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _MetricTile('KELEMBAPAN', '${overall.humidityAvg.round()}%',
                      'Tekanan ${overall.pressureAvg.round()} hPa'),
                  const SizedBox(width: 8),
                  _MetricTile('ANGIN & HUJAN', '${overall.windAvg.toStringAsFixed(1)} m/s',
                      'Hujan ${(overall.rainRatio * 100).round()}% sampel'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        SectionHeading(
          title: 'Cuaca per Sesi',
          action: '${overall.samples} sampel',
        ),
        const SizedBox(height: 8),
        if (sessions.isEmpty)
          Text('Detail sesi tidak tersedia.', style: AppText.caption())
        else
          ...sessions.map((session) {
            final summary = WeatherSummary.fromSamples(bySession[session.sessionKey] ?? const []);
            if (summary == null) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: f1Card(radius: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(session.name, style: AppText.label()),
                              const SizedBox(height: 2),
                              Text(sessionTime(session.dateStart), style: AppText.caption()),
                            ],
                          ),
                        ),
                        WeatherChip(
                          icon: historicalConditionIcon(summary.condition),
                          color: historicalConditionColor(summary.condition),
                          text: summary.condition,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _MiniStat('Udara', '${summary.airAvg.toStringAsFixed(1)}°C'),
                        _MiniStat('Trek', '${summary.trackAvg.toStringAsFixed(1)}°C'),
                        _MiniStat('Lembap', '${summary.humidityAvg.round()}%'),
                        _MiniStat('Angin', '${summary.windAvg.toStringAsFixed(1)} m/s'),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}

class _ForecastWeatherBody extends StatelessWidget {
  final Meeting meeting;
  final _WeatherMode mode;
  final List<Session> sessions;
  final List<ForecastHour> hours;
  final void Function(List<WeatherAlert> alerts, String sessionName) onNotifyAlert;

  const _ForecastWeatherBody({
    required this.meeting,
    required this.mode,
    required this.sessions,
    required this.hours,
    required this.onNotifyAlert,
  });

  @override
  Widget build(BuildContext context) {
    if (hours.isEmpty) {
      return const EmptyState('Prakiraan cuaca untuk tanggal ini belum tersedia.');
    }

    // Ambil jam utama: sesi Race jika akhir pekan GP, atau jam saat ini.
    Session? highlightSession;
    ForecastHour highlight = hours.first;
    if (mode == _WeatherMode.weekendForecast && sessions.isNotEmpty) {
      highlightSession = sessions.firstWhere(
        (s) => s.category == SessionCategory.race,
        orElse: () => sessions.last,
      );
      highlight = forecastAt(hours, highlightSession.dateStart) ?? hours.first;
    } else {
      highlight = forecastAt(hours, DateTime.now().toUtc()) ?? hours.first;
    }

    final alerts = assessForecast(highlight);
    final kColor = weatherKindColor(highlight.kind);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (mode == _WeatherMode.currentCircuit) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: f1Card(radius: 12, color: AppColors.surface2),
            child: Row(
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.muted, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Grand Prix masih lebih dari 15 hari lagi. Berikut kondisi cuaca lokasi sirkuit saat ini; prakiraan akhir pekan balapan akan muncul otomatis mendekati hari balapan.',
                    style: AppText.caption(AppColors.text),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kColor.withValues(alpha: .45)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: kColor.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(weatherKindIcon(highlight.kind), color: kColor, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          highlightSession != null
                              ? 'PRAKIRAAN ${highlightSession.name.toUpperCase()}'
                              : 'KONDISI SAAT INI',
                          style: AppText.overline(kColor),
                        ),
                        const SizedBox(height: 2),
                        Text('${highlight.kind.label} · ${highlight.temperature.toStringAsFixed(1)}°C',
                            style: AppText.titleMedium()),
                        const SizedBox(height: 2),
                        Text(
                          'Peluang hujan ${highlight.precipitationProbability}% · Awan ${highlight.cloudCover}%',
                          style: AppText.caption(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _MetricTile('SUHU UDARA', '${highlight.temperature.toStringAsFixed(1)}°C',
                      highlight.temperature >= 33 ? 'Panas tinggi' : 'Normal'),
                  const SizedBox(width: 8),
                  _MetricTile('PELUANG HUJAN', '${highlight.precipitationProbability}%',
                      highlight.kind.isWet ? 'Berpotensi basah' : 'Cenderung kering'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _MetricTile('KECEPATAN ANGIN', '${highlight.windSpeed.toStringAsFixed(1)} km/j',
                      highlight.windSpeed >= 30 ? 'Angin kencang' : 'Stabil'),
                  const SizedBox(width: 8),
                  _MetricTile('KELEMBAPAN', '${highlight.humidity.round()}%',
                      'Tutupan awan ${highlight.cloudCover}%'),
                ],
              ),
            ],
          ),
        ),
        if (alerts.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...alerts.map(
            (a) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: WeatherAlertCard(alert: a),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => onNotifyAlert(alerts, highlightSession?.name ?? 'Race'),
              icon: const Icon(Icons.notifications_active_outlined, size: 16, color: AppColors.red),
              label: Text('Kirim Notifikasi Peringatan', style: AppText.caption(AppColors.red)),
            ),
          ),
        ],
        if (mode == _WeatherMode.weekendForecast && sessions.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionHeading(title: 'Prakiraan per Sesi'),
          const SizedBox(height: 10),
          ...sessions.map((s) {
            final h = forecastAt(hours, s.dateStart);
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: f1Card(radius: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.name, style: AppText.label()),
                              const SizedBox(height: 2),
                              Text(sessionTime(s.dateStart), style: AppText.caption()),
                            ],
                          ),
                        ),
                        if (h != null) WeatherChip.forecast(h),
                      ],
                    ),
                    if (h != null) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _MiniStat('Suhu', '${h.temperature.toStringAsFixed(1)}°C'),
                          _MiniStat('Hujan', '${h.precipitationProbability}%'),
                          _MiniStat('Angin', '${h.windSpeed.round()} km/j'),
                          _MiniStat('Awan', '${h.cloudCover}%'),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
        const SizedBox(height: 16),
        SectionHeading(
          title: 'Prakiraan Per Jam',
          action: zoneLabel(),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: hours.length > 24 ? 24 : hours.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final h = hours[i];
              final c = weatherKindColor(h.kind);
              final d = toDisplay(h.timeUtc);
              return Container(
                width: 86,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: f1Card(radius: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${dayId(d.weekday)} ${clockText(h.timeUtc)}',
                        style: AppText.caption().copyWith(fontSize: 10)),
                    Icon(weatherKindIcon(h.kind), color: c, size: 22),
                    Text('${h.temperature.round()}°C', style: AppText.mono(14)),
                    Text('💧 ${h.precipitationProbability}%',
                        style: AppText.caption(const Color(0xFF42A5F5)).copyWith(fontSize: 10)),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label, value, sub;
  const _MetricTile(this.label, this.value, this.sub);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: f1Card(radius: 12, color: AppColors.surface2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.overline(AppColors.muted).copyWith(fontSize: 9)),
              const SizedBox(height: 4),
              Text(value, style: AppText.mono(18)),
              const SizedBox(height: 2),
              Text(sub, style: AppText.caption(), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      );
}

class _MiniStat extends StatelessWidget {
  final String label, value;
  const _MiniStat(this.label, this.value);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.caption().copyWith(fontSize: 10)),
            const SizedBox(height: 2),
            Text(value, style: AppText.mono(13)),
          ],
        ),
      );
}

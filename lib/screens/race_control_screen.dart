import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../models/openf1_models.dart';
import '../models/weather_models.dart';
import '../services/openf1_service.dart';
import '../widgets/f1_widgets.dart';
import '../widgets/weather_widgets.dart';

class _RaceControlData {
  final List<RaceControlMessage> messages;
  final WeatherSummary? weather;
  const _RaceControlData(this.messages, this.weather);
}

/// UAS: halaman Race Control & Kronologi Sesi dari endpoint `/race_control`
/// serta ringkasan cuaca aktual sesi dari `/weather`.
class RaceControlScreen extends StatefulWidget {
  final Meeting meeting;
  final Session session;
  final int round, total;

  const RaceControlScreen({
    super.key,
    required this.meeting,
    required this.session,
    required this.round,
    required this.total,
  });

  @override
  State<RaceControlScreen> createState() => _RaceControlScreenState();
}

class _RaceControlScreenState extends State<RaceControlScreen> {
  late Future<_RaceControlData> _future;
  String _filter = 'all';
  bool _newestFirst = true;

  @override
  void initState() {
    super.initState();
    _future = _load();
    AppSettings.timeZoneMode.addListener(_refreshUi);
  }

  @override
  void dispose() {
    AppSettings.timeZoneMode.removeListener(_refreshUi);
    super.dispose();
  }

  void _refreshUi() {
    if (mounted) setState(() {});
  }

  Future<_RaceControlData> _load() async {
    final messages = await openF1.raceControl(widget.session.sessionKey);
    WeatherSummary? summary;
    try {
      final samples = await openF1.weather(widget.session.sessionKey);
      summary = WeatherSummary.fromSamples(samples);
    } catch (_) {}
    return _RaceControlData(messages, summary);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: const AppBottomNav(active: ShellTab.grandPrix, nested: true),
        body: SafeArea(
          child: Column(
            children: [
              ScreenBackHeader('Race Control · ${widget.session.name}'),
              Expanded(
                child: FutureBuilder<_RaceControlData>(
                  future: _future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LoadingState('Memuat kronologi Race Control...');
                    }
                    if (snapshot.hasError) {
                      return ErrorState(
                        error: snapshot.error,
                        onRetry: () => setState(() => _future = _load()),
                      );
                    }

                    final data = snapshot.data!;
                    if (data.messages.isEmpty) {
                      return const EmptyState('Belum ada pesan Race Control untuk sesi ini.');
                    }

                    final scCount = data.messages.where((m) => m.group == 'safety_car').length;
                    final flagCount = data.messages.where((m) => m.group == 'flag').length;
                    final penCount = data.messages.where((m) => m.group == 'penalty').length;

                    var visible = _filter == 'all'
                        ? List<RaceControlMessage>.of(data.messages)
                        : data.messages.where((m) => m.group == _filter).toList();
                    if (_newestFirst) visible = visible.reversed.toList();

                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        EventContextCard(
                          meeting: widget.meeting,
                          round: widget.round,
                          total: widget.total,
                        ),
                        const SizedBox(height: 12),
                        if (data.weather != null) ...[
                          _SessionWeatherBanner(summary: data.weather!),
                          const SizedBox(height: 12),
                        ],
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: f1Card(radius: 14),
                          child: Row(
                            children: [
                              _CountCol('${data.messages.length}', 'PESAN', AppColors.text),
                              _CountCol('$flagCount', 'BENDERA', AppColors.gold),
                              _CountCol('$scCount', 'SAFETY CAR', const Color(0xFFFF9800)),
                              _CountCol('$penCount', 'PENALTI', AppColors.red),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    _filterChip('all', 'Semua'),
                                    _filterChip('flag', 'Bendera'),
                                    _filterChip('safety_car', 'Safety Car'),
                                    _filterChip('penalty', 'Penalti'),
                                    _filterChip('other', 'Lainnya'),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => setState(() => _newestFirst = !_newestFirst),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                decoration: f1Card(radius: 10, color: AppColors.surface2),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _newestFirst ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                                      size: 14,
                                      color: AppColors.text,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _newestFirst ? 'Terbaru' : 'Awal',
                                      style: AppText.caption(AppColors.text),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (visible.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: f1Card(),
                            child: Text(
                              'Tidak ada pesan pada kategori ini.',
                              style: AppText.caption(),
                              textAlign: TextAlign.center,
                            ),
                          )
                        else
                          ...visible.map(
                            (msg) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _RaceControlRow(message: msg),
                            ),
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

  Widget _filterChip(String id, String label) {
    final active = _filter == id;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: () => setState(() => _filter = id),
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: active ? AppColors.red : AppColors.surface,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: active ? AppColors.red : AppColors.border),
          ),
          child: Text(
            label,
            style: AppText.caption(active ? AppColors.text : AppColors.muted)
                .copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _SessionWeatherBanner extends StatelessWidget {
  final WeatherSummary summary;
  const _SessionWeatherBanner({required this.summary});

  @override
  Widget build(BuildContext context) {
    final c = historicalConditionColor(summary.condition);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: f1Card(radius: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: c.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(historicalConditionIcon(summary.condition), color: c, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cuaca Sesi · ${summary.condition}', style: AppText.label()),
                const SizedBox(height: 2),
                Text(
                  'Udara ${summary.airAvg.toStringAsFixed(1)}°C · Trek ${summary.trackAvg.toStringAsFixed(1)}°C · Lembap ${summary.humidityAvg.round()}%',
                  style: AppText.caption(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountCol extends StatelessWidget {
  final String value, label;
  final Color color;
  const _CountCol(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Text(value, style: AppText.mono(18, color: color)),
            const SizedBox(height: 2),
            Text(label, style: AppText.overline(AppColors.muted).copyWith(fontSize: 9)),
          ],
        ),
      );
}

class _RaceControlRow extends StatelessWidget {
  final RaceControlMessage message;
  const _RaceControlRow({required this.message});

  Color _accent() {
    final flag = (message.flag ?? '').toUpperCase();
    if (flag.contains('RED')) return AppColors.red;
    if (flag.contains('YELLOW')) return AppColors.gold;
    if (flag.contains('GREEN') || flag.contains('CLEAR')) return const Color(0xFF26A69A);
    if (flag.contains('BLUE')) return const Color(0xFF42A5F5);
    if (message.group == 'safety_car') return const Color(0xFFFF9800);
    if (message.group == 'penalty') return const Color(0xFFEF5350);
    return AppColors.muted;
  }

  String _tagLabel() {
    if (message.flag != null && message.flag!.isNotEmpty) return message.flag!.toUpperCase();
    return switch (message.group) {
      'safety_car' => 'SAFETY CAR',
      'penalty' => 'STEWARDS',
      _ => message.category.toUpperCase(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: f1Card(radius: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 4,
            height: 46,
            decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _tagLabel(),
                        style: AppText.overline(accent).copyWith(fontSize: 9),
                      ),
                    ),
                    if (message.lapNumber != null) ...[
                      const SizedBox(width: 6),
                      Text('LAP ${message.lapNumber}', style: AppText.mono(11, color: AppColors.muted)),
                    ],
                    if (message.sector != null) ...[
                      const SizedBox(width: 6),
                      Text('S${message.sector}', style: AppText.mono(11, color: AppColors.muted)),
                    ],
                    const Spacer(),
                    Text(
                      '${clockText(message.date)} ${zoneLabel(message.date)}',
                      style: AppText.mono(11, color: AppColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(message.message, style: AppText.body()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

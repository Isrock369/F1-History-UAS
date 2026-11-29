import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../models/openf1_models.dart';
import '../services/openf1_service.dart';
import '../services/reminder_service.dart';
import '../services/schedule_repository.dart';
import '../widgets/f1_widgets.dart';
import '../widgets/weather_widgets.dart';
import 'circuit_weather_screen.dart';
import 'session_result_screen.dart';

class GrandPrixDetailScreen extends StatefulWidget {
  final Meeting meeting;
  final int round, total;
  const GrandPrixDetailScreen({
    super.key,
    required this.meeting,
    required this.round,
    required this.total,
  });

  @override
  State<GrandPrixDetailScreen> createState() => _GrandPrixDetailScreenState();
}

class _GrandPrixDetailScreenState extends State<GrandPrixDetailScreen> {
  late Future<List<Session>> future;

  @override
  void initState() {
    super.initState();
    future = openF1.sessions(widget.meeting.meetingKey);
    AppSettings.timeZoneMode.addListener(_refreshUi);
    AppSettings.userLocation.addListener(_refreshUi);
    reminders.entries.addListener(_refreshUi);
  }

  @override
  void dispose() {
    AppSettings.timeZoneMode.removeListener(_refreshUi);
    AppSettings.userLocation.removeListener(_refreshUi);
    reminders.entries.removeListener(_refreshUi);
    super.dispose();
  }

  void _refreshUi() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleSessionReminder(Session session) async {
    if (reminders.isScheduled(session.sessionKey)) {
      await reminders.remove(session.sessionKey);
      if (!mounted) return;
      _snack('Pengingat ${session.name} dimatikan.');
      return;
    }

    final ok = await reminders.requestPermission();
    if (!mounted) return;
    if (!ok) {
      _snack('Izin notifikasi belum aktif.');
      return;
    }

    final entry = ReminderEntry.fromScheduled(ScheduledSession(session, widget.meeting));
    await reminders.add(entry);
    if (!mounted) return;
    final lead = AppSettings.reminderLead.value;
    _snack('Pengingat ${session.name} aktif ($lead menit sebelum sesi).');
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surface2,
          content: Text(message, style: AppText.body()),
        ),
      );
  }

  void _openWeather() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CircuitWeatherScreen(
          meeting: widget.meeting,
          round: widget.round,
          total: widget.total,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final distanceLabel = circuitDistanceLabel(
      AppSettings.userLocation.value,
      widget.meeting.circuitKey,
    );

    return Scaffold(
      bottomNavigationBar: const AppBottomNav(active: ShellTab.grandPrix, nested: true),
      body: SafeArea(
        child: Column(
          children: [
            const ScreenBackHeader('Detail Grand Prix'),
            Expanded(
              child: FutureBuilder<List<Session>>(
                future: future,
                builder: (context, s) {
                  if (s.connectionState != ConnectionState.done) {
                    return const LoadingState('Memuat sesi...');
                  }
                  if (s.hasError) {
                    return ErrorState(
                      error: s.error,
                      onRetry: () => setState(() => future = openF1.sessions(widget.meeting.meetingKey)),
                    );
                  }
                  final sessions = s.data ?? [];
                  final race = sessions
                      .where((x) => x.type.toLowerCase() == 'race' || x.name.toLowerCase() == 'race')
                      .toList();
                  final doneCount = sessions.where((x) => x.isFinished()).length;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      EventContextCard(
                        meeting: widget.meeting,
                        round: widget.round,
                        total: widget.total,
                      ),
                      const SizedBox(height: 12),
                      _CircuitOverview(
                        meeting: widget.meeting,
                        sessionCount: sessions.length,
                      ),
                      const SizedBox(height: 12),
                      _WeatherShortcutCard(
                        meeting: widget.meeting,
                        distanceLabel: distanceLabel,
                        onTap: _openWeather,
                      ),
                      const SizedBox(height: 18),
                      SectionHeading(
                        title: 'Sesi akhir pekan',
                        action: '$doneCount / ${sessions.length} selesai',
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pilih sesi selesai untuk melihat hasil, atau ketuk lonceng pada sesi mendatang untuk pengingat.',
                        style: AppText.caption(),
                      ),
                      const SizedBox(height: 10),
                      ...sessions.map(
                        (x) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: _SessionRow(
                            session: x,
                            meeting: widget.meeting,
                            reminded: reminders.isScheduled(x.sessionKey),
                            onToggleReminder: x.isFinished() ? null : () => _toggleSessionReminder(x),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SessionResultScreen(
                                  meeting: widget.meeting,
                                  session: x,
                                  round: widget.round,
                                  total: widget.total,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (race.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        PrimaryButton(
                          text: race.last.isFinished()
                              ? 'Lihat hasil Race  ↗'
                              : 'Pantau cuaca Race  ↗',
                          height: 44,
                          onTap: race.last.isFinished()
                              ? () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => SessionResultScreen(
                                        meeting: widget.meeting,
                                        session: race.last,
                                        round: widget.round,
                                        total: widget.total,
                                      ),
                                    ),
                                  )
                              : _openWeather,
                        ),
                      ],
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

class _CircuitOverview extends StatelessWidget {
  final Meeting meeting;
  final int sessionCount;
  const _CircuitOverview({required this.meeting, required this.sessionCount});

  @override
  Widget build(BuildContext context) {
    final badgeText = meeting.isPast()
        ? 'SELESAI'
        : meeting.isUpcoming()
            ? 'MENDATANG'
            : 'BERLANGSUNG';
    return Container(
      decoration: f1Card(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          SizedBox(
            height: 170,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Container(color: AppColors.surface2),
                if (meeting.circuitImage.isNotEmpty)
                  Image.network(
                    meeting.circuitImage,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x220B0B0F), Color(0xF00B0B0F)],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  top: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(badgeText, style: AppText.overline(AppColors.text)),
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 14,
                  right: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(meeting.circuitShortName.toUpperCase(), style: AppText.titleLarge()),
                      Text('${meeting.location} · ${meeting.countryName}', style: AppText.caption()),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _Telemetry('${meeting.year}', 'MUSIM'),
                _Telemetry('$sessionCount', 'SESI'),
                _Telemetry(
                  meeting.circuitType.toUpperCase().contains('STREET') ? 'STREET' : 'PERMANEN',
                  'TIPE',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeatherShortcutCard extends StatelessWidget {
  final Meeting meeting;
  final String? distanceLabel;
  final VoidCallback onTap;
  const _WeatherShortcutCard({
    required this.meeting,
    required this.distanceLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      meeting.isPast()
          ? 'Telemetri suhu lintasan, udara & hujan aktual'
          : 'Prakiraan hujan, mendung, panas & peringatan cuaca',
      'Zona ${offsetLabel(meeting.gmtOffset)}',
      if (distanceLabel != null) distanceLabel!,
    ];
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: f1Card(),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF42A5F5).withValues(alpha: .14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.cloud_outlined, color: Color(0xFF42A5F5), size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cuaca & Kondisi Sirkuit', style: AppText.label()),
                  const SizedBox(height: 2),
                  Text(
                    subtitleParts.join(' · '),
                    style: AppText.caption(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
          ],
        ),
      ),
    );
  }
}

class _Telemetry extends StatelessWidget {
  final String value, label;
  const _Telemetry(this.value, this.label);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: AppText.mono(value.length > 7 ? 15 : 22)),
            const SizedBox(height: 4),
            Text(label, style: AppText.overline(AppColors.muted)),
          ],
        ),
      );
}

class _SessionRow extends StatelessWidget {
  final Session session;
  final Meeting meeting;
  final bool reminded;
  final VoidCallback? onToggleReminder;
  final VoidCallback onTap;

  const _SessionRow({
    required this.session,
    required this.meeting,
    required this.reminded,
    required this.onToggleReminder,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: f1Card(),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.schedule, color: AppColors.red, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(session.name, style: AppText.label()),
                    const SizedBox(height: 2),
                    Text(sessionTime(session.dateStart), style: AppText.caption(AppColors.text)),
                    const SizedBox(height: 1),
                    Text(
                      'Sirkuit: ${circuitTime(session.dateStart, meeting.gmtOffset)}',
                      style: AppText.caption(),
                    ),
                  ],
                ),
              ),
              if (onToggleReminder != null)
                IconButton(
                  tooltip: reminded ? 'Matikan pengingat' : 'Aktifkan pengingat',
                  onPressed: onToggleReminder,
                  icon: Icon(
                    reminded
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    color: reminded ? AppColors.red : AppColors.muted,
                    size: 20,
                  ),
                )
              else
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
            ],
          ),
        ),
      );
}

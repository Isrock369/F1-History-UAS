import 'package:flutter/material.dart';
import '../core/app_settings.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../core/formatters.dart';
import '../models/openf1_models.dart';
import '../services/openf1_service.dart';
import '../widgets/f1_widgets.dart';
import 'circuit_weather_screen.dart';
import 'race_control_screen.dart';

class SessionData {
  final List<SessionResult> results;
  final Map<int, Driver> drivers;
  final Map<int, DriverStanding> standings;
  const SessionData(this.results, this.drivers, this.standings);
}

class SessionResultScreen extends StatefulWidget {
  final Meeting meeting;
  final Session session;
  final int round, total;
  const SessionResultScreen({
    super.key,
    required this.meeting,
    required this.session,
    required this.round,
    required this.total,
  });

  @override
  State<SessionResultScreen> createState() => _SessionResultScreenState();
}

class _SessionResultScreenState extends State<SessionResultScreen> {
  late Session activeSession;
  late Future<SessionData> future;
  List<Session> practiceSessions = const [];

  bool _race(Session s) => s.type.toLowerCase() == 'race' || s.name.toLowerCase() == 'race';
  bool _quali(Session s) => s.type.toLowerCase().contains('qualifying') || s.name.toLowerCase().contains('qualifying');
  bool _practice(Session s) => s.type.toLowerCase().contains('practice') || s.name.toLowerCase().contains('practice');

  @override
  void initState() {
    super.initState();
    activeSession = widget.session;
    future = _initialLoad();
    AppSettings.timeZoneMode.addListener(_onTimeZoneChanged);
  }

  @override
  void dispose() {
    AppSettings.timeZoneMode.removeListener(_onTimeZoneChanged);
    super.dispose();
  }

  void _onTimeZoneChanged() {
    if (mounted) setState(() {});
  }

  Future<SessionData> _initialLoad() async {
    if (_practice(activeSession)) {
      try {
        final all = await openF1.sessions(widget.meeting.meetingKey);
        practiceSessions = all.where(_practice).toList();
      } catch (_) {
        practiceSessions = [activeSession];
      }
    }
    return _load(activeSession);
  }

  Future<SessionData> _load(Session session) async {
    final results = await openF1.sessionResults(session.sessionKey);
    final drivers = await openF1.drivers(session.sessionKey);
    Map<int, DriverStanding> standings = {};
    if (_race(session)) {
      try {
        final list = await openF1.driverStandings(session.sessionKey);
        standings = {for (final x in list) x.driverNumber: x};
      } catch (_) {}
    }
    return SessionData(results, drivers, standings);
  }

  void _selectPractice(Session session) {
    if (session.sessionKey == activeSession.sessionKey) return;
    setState(() {
      activeSession = session;
      future = _load(session);
    });
  }

  String get title => _race(activeSession)
      ? 'Hasil Race'
      : _quali(activeSession)
          ? 'Hasil Kualifikasi'
          : 'Hasil Latihan';

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: const AppBottomNav(active: ShellTab.grandPrix, nested: true),
        body: SafeArea(
          child: Column(
            children: [
              ScreenBackHeader(title),
              Expanded(
                child: FutureBuilder<SessionData>(
                  future: future,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LoadingState('Memuat hasil...');
                    }
                    if (snapshot.hasError) {
                      return ErrorState(error: snapshot.error, onRetry: () => setState(() => future = _load(activeSession)));
                    }
                    final data = snapshot.data!;
                    if (data.results.isEmpty) return const EmptyState('Hasil sesi belum tersedia.');

                    if (_race(activeSession)) {
                      return _RaceBody(widget: widget, session: activeSession, data: data);
                    }
                    if (_quali(activeSession)) {
                      return _QualiBody(widget: widget, session: activeSession, data: data);
                    }
                    return _PracticeBody(
                      widget: widget,
                      session: activeSession,
                      data: data,
                      practiceSessions: practiceSessions,
                      onSelect: _selectPractice,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
}

class _BaseTop extends StatelessWidget {
  final SessionResultScreen widget;
  final Session session;
  const _BaseTop(this.widget, this.session);
  @override
  Widget build(BuildContext context) => Column(
        children: [
          EventContextCard(meeting: widget.meeting, round: widget.round, total: widget.total),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _SessionMetaAction(
                  icon: Icons.cloud_outlined,
                  color: const Color(0xFF42A5F5),
                  label: 'Cuaca Sirkuit',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CircuitWeatherScreen(
                        meeting: widget.meeting,
                        round: widget.round,
                        total: widget.total,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SessionMetaAction(
                  icon: Icons.flag_outlined,
                  color: AppColors.gold,
                  label: 'Race Control',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RaceControlScreen(
                        meeting: widget.meeting,
                        session: session,
                        round: widget.round,
                        total: widget.total,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      );
}

class _SessionMetaAction extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;
  const _SessionMetaAction({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: f1Card(radius: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  style: AppText.caption(AppColors.text).copyWith(fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
}

class _RaceBody extends StatelessWidget {
  final SessionResultScreen widget;
  final Session session;
  final SessionData data;
  const _RaceBody({required this.widget, required this.session, required this.data});

  @override
  Widget build(BuildContext context) {
    final winner = data.results.first;
    final finished = data.results.where((r) => !r.dnf && !r.dns && !r.dsq).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _BaseTop(widget, session),
        const SizedBox(height: 18),
        SectionHeading(title: 'Race · ${widget.meeting.location}', action: 'Selesai'),
        const SizedBox(height: 5),
        Text(sessionTime(session.dateStart), style: AppText.caption()),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: f1Card(radius: 12),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${winner.numberOfLaps}', style: AppText.mono(24)),
                  Text('LAP', style: AppText.overline(AppColors.muted)),
                ],
              ),
              const SizedBox(width: 18),
              Container(width: 1, height: 42, color: AppColors.border),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(durationText(winner.duration), style: AppText.mono(18)),
                    const SizedBox(height: 2),
                    Text('WAKTU PEMENANG', style: AppText.overline(AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionHeading(title: 'Klasifikasi akhir', action: '${data.results.length} pembalap'),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Text('POS / PEMBALAP', style: AppText.overline(AppColors.muted)),
              const Spacer(),
              Text('GAP / POIN', style: AppText.overline(AppColors.muted)),
            ],
          ),
        ),
        const SizedBox(height: 4),
        ...data.results.map((result) {
          final standing = data.standings[result.driverNumber];
          final points = standing == null ? '' : '${compactNumber(standing.racePoints)} poin';
          final status = result.dsq
              ? 'DSQ'
              : result.dns
                  ? 'DNS'
                  : result.dnf
                      ? 'DNF'
                      : result.position == 1
                          ? 'Pemenang'
                          : gapText(result.gapToLeader);
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ClassificationRow(
              position: result.position,
              driver: data.drivers[result.driverNumber],
              rightTop: status,
              rightBottom: points,
            ),
          );
        }),
        const SizedBox(height: 8),
        Text(
          '$finished finis · ${data.results.length - finished} DNF/DNS/DSQ.',
          style: AppText.caption(),
        ),
      ],
    );
  }
}

class _QualiBody extends StatelessWidget {
  final SessionResultScreen widget;
  final Session session;
  final SessionData data;
  const _QualiBody({required this.widget, required this.session, required this.data});

  String phase(dynamic duration, int index) {
    if (duration is List && duration.length > index && duration[index] != null) {
      return durationText(duration[index]);
    }
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    final pole = data.results.first;
    final q3 = data.results.where((r) => r.position > 0 && r.position <= 10).toList();
    final q2 = data.results.where((r) => r.position >= 11 && r.position <= 15).toList();
    final q1 = data.results.where((r) => r.position >= 16).toList();
    final unclassified = data.results.where((r) => r.position <= 0).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _BaseTop(widget, session),
        const SizedBox(height: 18),
        SectionHeading(title: 'Kualifikasi', action: 'Selesai'),
        const SizedBox(height: 5),
        Text(sessionTime(session.dateStart), style: AppText.caption()),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: f1Card(radius: 12),
          child: Row(
            children: [
              Text('P1', style: AppText.mono(28, color: AppColors.gold)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('POLE POSITION', style: AppText.overline()),
                    const SizedBox(height: 3),
                    Text(data.drivers[pole.driverNumber]?.fullName ?? 'Driver #${pole.driverNumber}', style: AppText.label()),
                  ],
                ),
              ),
              Text(phase(pole.duration, 2), style: AppText.mono(15)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${data.results.length} pembalap · Tanda — berarti tidak lolos ke tahap berikutnya.',
          style: AppText.caption(),
        ),
        const SizedBox(height: 18),
        if (q3.isNotEmpty) ...[
          SectionHeading(title: 'Q3 · Perebutan pole', action: 'P1–P${q3.length}'),
          const SizedBox(height: 8),
          ...q3.map((r) => Padding(padding: const EdgeInsets.only(bottom: 8), child: _QualifyingCard(result: r, driver: data.drivers[r.driverNumber], highlightQ3: r.position == 1))),
        ],
        if (q2.isNotEmpty) ...[
          const SizedBox(height: 10),
          SectionHeading(title: 'Gugur di Q2', action: 'P11–P15'),
          const SizedBox(height: 8),
          ...q2.map((r) => Padding(padding: const EdgeInsets.only(bottom: 8), child: _QualifyingCard(result: r, driver: data.drivers[r.driverNumber]))),
        ],
        if (q1.isNotEmpty) ...[
          const SizedBox(height: 10),
          SectionHeading(title: 'Gugur di Q1', action: 'P16–P${data.results.length}'),
          const SizedBox(height: 8),
          ...q1.map((r) => Padding(padding: const EdgeInsets.only(bottom: 8), child: _QualifyingCard(result: r, driver: data.drivers[r.driverNumber]))),
          if (unclassified.isNotEmpty) ...[
            const SizedBox(height: 12),
            SectionHeading(title: 'Tidak terklasifikasi', action: '${unclassified.length} pembalap'),
            const SizedBox(height: 8),
            ...unclassified.map((r) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _QualifyingCard(result: r, driver: data.drivers[r.driverNumber]),
            )),
          ],
        ],
        const SizedBox(height: 8),
        Text('Waktu terbaik setiap tahap ditampilkan dalam menit:detik.milidetik.', style: AppText.caption()),
      ],
    );
  }
}

class _QualifyingCard extends StatelessWidget {
  final SessionResult result;
  final Driver? driver;
  final bool highlightQ3;
  const _QualifyingCard({required this.result, required this.driver, this.highlightQ3 = false});

  String phase(int index) {
    final d = result.duration;
    if (d is List && d.length > index && d[index] != null) return durationText(d[index]);
    return '—';
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: f1Card(),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  SizedBox(width: 32, child: Text('P${result.position}', style: AppText.label(positionColor(result.position)))),
                  Container(
                    width: 4,
                    height: 36,
                    decoration: BoxDecoration(color: teamColor(driver?.teamColour ?? ''), borderRadius: BorderRadius.circular(2)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(driver?.fullName ?? 'Driver #${result.driverNumber}', style: AppText.label()),
                        const SizedBox(height: 2),
                        Text('${driver?.teamName ?? '-'} · #${driver?.number ?? result.driverNumber}', style: AppText.caption()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(child: _StageTime('Q1', phase(0))),
                  Expanded(child: _StageTime('Q2', phase(1))),
                  Expanded(child: _StageTime('Q3', phase(2), highlight: highlightQ3)),
                ],
              ),
            ),
          ],
        ),
      );
}

class _StageTime extends StatelessWidget {
  final String label, value;
  final bool highlight;
  const _StageTime(this.label, this.value, {this.highlight = false});
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.overline(AppColors.muted)),
          const SizedBox(height: 4),
          Text(value, style: AppText.mono(12, color: highlight ? AppColors.gold : (value == '—' ? AppColors.muted : AppColors.text), weight: FontWeight.w500)),
        ],
      );
}

class _PracticeBody extends StatelessWidget {
  final SessionResultScreen widget;
  final Session session;
  final SessionData data;
  final List<Session> practiceSessions;
  final ValueChanged<Session> onSelect;
  const _PracticeBody({
    required this.widget,
    required this.session,
    required this.data,
    required this.practiceSessions,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final fastest = data.results.first;
    final practiceNumber = practiceSessions.indexWhere((s) => s.sessionKey == session.sessionKey) + 1;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        _BaseTop(widget, session),
        const SizedBox(height: 12),
        if (practiceSessions.isNotEmpty) _PracticeSelector(sessions: practiceSessions, active: session, onSelect: onSelect),
        const SizedBox(height: 12),
        SectionHeading(
          title: practiceNumber > 0 ? 'Latihan $practiceNumber' : session.name,
          action: session.dateEnd.isBefore(DateTime.now()) ? 'Selesai' : 'Terjadwal',
        ),
        const SizedBox(height: 5),
        Text(sessionTime(session.dateStart), style: AppText.caption()),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: f1Card(radius: 12),
          child: Row(
            children: [
              Container(width: 3, height: 38, decoration: BoxDecoration(color: AppColors.red, borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('LAP TERCEPAT', style: AppText.overline()),
                    const SizedBox(height: 4),
                    Text('${data.drivers[fastest.driverNumber]?.fullName ?? 'Driver'} · #${fastest.driverNumber}', style: AppText.label()),
                  ],
                ),
              ),
              Text(durationText(fastest.duration), style: AppText.mono(18)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SectionHeading(title: 'Klasifikasi latihan', action: '${data.results.length} pembalap'),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Text('POS / PEMBALAP', style: AppText.overline(AppColors.muted)),
              const Spacer(),
              Text('TERBAIK / LAP', style: AppText.overline(AppColors.muted)),
            ],
          ),
        ),
        const SizedBox(height: 4),
        ...data.results.map(
          (result) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ClassificationRow(
              position: result.position,
              driver: data.drivers[result.driverNumber],
              rightTop: durationText(result.duration),
              rightBottom: '${result.numberOfLaps} lap',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('Urutan berdasarkan lap terbaik; total lap ditampilkan untuk setiap pembalap.', style: AppText.caption()),
      ],
    );
  }
}

class _PracticeSelector extends StatelessWidget {
  final List<Session> sessions;
  final Session active;
  final ValueChanged<Session> onSelect;
  const _PracticeSelector({required this.sessions, required this.active, required this.onSelect});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: AppColors.surface2, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: List.generate(sessions.length, (i) {
            final session = sessions[i];
            final selected = session.sessionKey == active.sessionKey;
            return Expanded(
              child: InkWell(
                onTap: () => onSelect(session),
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.red : AppColors.surface2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Text('FP${i + 1}', style: AppText.label(selected ? AppColors.text : AppColors.muted)),
                      const SizedBox(height: 2),
                      Text(session.dateEnd.isBefore(DateTime.now()) ? 'Selesai' : 'Terjadwal', style: AppText.caption(selected ? AppColors.text : AppColors.muted).copyWith(fontSize: 10)),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      );
}

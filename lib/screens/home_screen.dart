import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_settings.dart';
import '../core/theme.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../models/openf1_models.dart';
import '../services/openf1_service.dart';
import '../services/reminder_service.dart';
import '../widgets/f1_widgets.dart';
import 'grand_prix_detail_screen.dart';
import 'session_result_screen.dart';

class HomeData {
  final List<Meeting> meetings;
  final Meeting resultMeeting;
  final List<Session> resultMeetingSessions;
  final Session resultRace;
  final List<SessionResult> resultRows;
  final Map<int, Driver> resultDrivers;

  const HomeData(
    this.meetings,
    this.resultMeeting,
    this.resultMeetingSessions,
    this.resultRace,
    this.resultRows,
    this.resultDrivers,
  );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<HomeData> future;
  final PageController _heroController = PageController(viewportFraction: .94);
  final Map<int, Future<List<Session>>> _sessionFutures = {};
  String name = 'Fans F1';
  int _heroPage = 0;
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = SeasonNav.year.value;
    future = load();
    SeasonNav.year.addListener(_onSeasonChanged);
    AppSettings.timeZoneMode.addListener(_onPreferenceChanged);
    reminders.entries.addListener(_onPreferenceChanged);
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => name = p.getString('name') ?? 'Fans F1');
    });
  }

  @override
  void dispose() {
    SeasonNav.year.removeListener(_onSeasonChanged);
    AppSettings.timeZoneMode.removeListener(_onPreferenceChanged);
    reminders.entries.removeListener(_onPreferenceChanged);
    _heroController.dispose();
    super.dispose();
  }

  void _onPreferenceChanged() {
    if (mounted) setState(() {});
  }

  void _onSeasonChanged() {
    final next = SeasonNav.year.value;
    if (!mounted || next == _year) return;
    setState(() {
      _year = next;
      _heroPage = 0;
      _sessionFutures.clear();
      future = load();
    });
    if (_heroController.hasClients) {
      _heroController.jumpToPage(0);
    }
  }

  Future<HomeData> load() async {
    final meetings = await openF1.meetings(_year);
    if (meetings.isEmpty) {
      throw const OpenF1Exception('Kalender musim tidak tersedia.');
    }

    final now = DateTime.now().toUtc();
    Meeting resultMeeting = meetings.first;
    for (final meeting in meetings) {
      if (!meeting.dateEnd.isAfter(now)) resultMeeting = meeting;
    }

    final resultMeetingSessions = await openF1.sessions(resultMeeting.meetingKey);
    if (resultMeetingSessions.isEmpty) {
      throw const OpenF1Exception('Sesi Grand Prix terakhir tidak tersedia.');
    }

    final races = resultMeetingSessions
        .where((s) => s.type.toLowerCase() == 'race' || s.name.toLowerCase() == 'race')
        .toList();
    final resultRace = races.isNotEmpty ? races.last : resultMeetingSessions.last;
    List<SessionResult> resultRows = const [];
    Map<int, Driver> resultDrivers = const {};
    if (resultRace.isFinished(now)) {
      try {
        resultRows = await openF1.sessionResults(resultRace.sessionKey);
        resultDrivers = await openF1.drivers(resultRace.sessionKey);
      } catch (_) {}
    }

    return HomeData(
      meetings,
      resultMeeting,
      resultMeetingSessions,
      resultRace,
      resultRows,
      resultDrivers,
    );
  }

  List<Meeting> _heroMeetings(List<Meeting> meetings) {
    final now = DateTime.now().toUtc();
    var anchor = meetings.indexWhere((m) => m.dateEnd.isAfter(now));
    if (anchor < 0) anchor = meetings.length - 1;

    final candidates = <int>[
      anchor,
      anchor - 1,
      anchor + 1,
      anchor - 2,
      anchor + 2,
    ];

    final out = <Meeting>[];
    final used = <int>{};
    for (final index in candidates) {
      if (index >= 0 && index < meetings.length && used.add(index)) {
        out.add(meetings[index]);
      }
    }
    return out;
  }

  Future<List<Session>> _sessionsFor(Meeting meeting, HomeData data) {
    if (meeting.meetingKey == data.resultMeeting.meetingKey) {
      return _sessionFutures.putIfAbsent(
        meeting.meetingKey,
        () => Future<List<Session>>.value(data.resultMeetingSessions),
      );
    }
    return _sessionFutures.putIfAbsent(
      meeting.meetingKey,
      () => openF1.sessions(meeting.meetingKey),
    );
  }

  String _heroBadge(Meeting meeting, HomeData data) {
    final now = DateTime.now().toUtc();
    if (meeting.meetingKey == data.resultMeeting.meetingKey) return 'GRAND PRIX TERAKHIR';
    if (meeting.dateStart.isAfter(now)) return 'GRAND PRIX BERIKUTNYA';
    return 'SOROTAN MUSIM ${meeting.year}';
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: FutureBuilder<HomeData>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LoadingState('Memuat data...');
            }
            if (snapshot.hasError) {
              return ErrorState(
                error: snapshot.error,
                onRetry: () => setState(() {
                  _heroPage = 0;
                  _sessionFutures.clear();
                  future = load();
                }),
              );
            }

            final data = snapshot.data!;
            final heroMeetings = _heroMeetings(data.meetings);
            final safeHeroPage = _heroPage < 0
                ? 0
                : (_heroPage >= heroMeetings.length ? heroMeetings.length - 1 : _heroPage);
            final selectedMeeting = heroMeetings[safeHeroPage];
            final selectedRound = data.meetings.indexWhere(
                  (m) => m.meetingKey == selectedMeeting.meetingKey,
                ) +
                1;
            final completed = data.meetings
                .where((m) => !m.dateEnd.isAfter(DateTime.now().toUtc()))
                .length;
            final podium = data.resultRows.take(3).toList();
            final resultRound = data.meetings.indexWhere(
                  (m) => m.meetingKey == data.resultMeeting.meetingKey,
                ) +
                1;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Brand(),
                          const SizedBox(height: 5),
                          Text('Halo, $name!', style: AppText.titleLarge()),
                        ],
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: 'Buka profil',
                      child: Tooltip(
                        message: 'Profil',
                        child: InkWell(
                          onTap: () => ShellNav.index.value = ShellTab.profile,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: f1Card(radius: 16),
                            child: const Icon(
                              Icons.sports_motorsports_outlined,
                              color: AppColors.red,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SeasonSummary(
                  year: _year,
                  completed: completed,
                  total: data.meetings.length,
                ),
                const SizedBox(height: 10),
                _ScheduleQuickCard(
                  reminderCount: reminders.entries.value.length,
                  zone: zoneLabel(),
                  onTap: () => ShellNav.index.value = ShellTab.schedule,
                ),
                const SizedBox(height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sorotan Grand Prix', style: AppText.titleMedium()),
                          const SizedBox(height: 3),
                          Text(
                            'Geser kartu untuk menjelajahi balapan lain.',
                            style: AppText.caption(),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${safeHeroPage + 1}/${heroMeetings.length}',
                      style: AppText.mono(12, color: AppColors.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 314,
                  child: PageView.builder(
                    controller: _heroController,
                    itemCount: heroMeetings.length,
                    onPageChanged: (value) => setState(() => _heroPage = value),
                    itemBuilder: (context, index) {
                      final meeting = heroMeetings[index];
                      final round = data.meetings.indexWhere(
                            (m) => m.meetingKey == meeting.meetingKey,
                          ) +
                          1;
                      return Padding(
                        padding: EdgeInsets.only(right: index == heroMeetings.length - 1 ? 0 : 10),
                        child: FeaturedMeetingCard(
                          meeting: meeting,
                          round: round,
                          total: data.meetings.length,
                          badge: _heroBadge(meeting, data),
                          accent: meetingAccentColor(meeting.countryCode),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => GrandPrixDetailScreen(
                                meeting: meeting,
                                round: round,
                                total: data.meetings.length,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    heroMeetings.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: index == safeHeroPage ? 22 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: index == safeHeroPage ? AppColors.red : AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeading(
                  title: 'Sesi ${selectedMeeting.circuitShortName}',
                  action: 'Detail GP',
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => GrandPrixDetailScreen(
                        meeting: selectedMeeting,
                        round: selectedRound,
                        total: data.meetings.length,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${selectedMeeting.location} · ${dateRange(selectedMeeting.dateStart, selectedMeeting.dateEnd)}',
                  style: AppText.caption(),
                ),
                const SizedBox(height: 10),
                FutureBuilder<List<Session>>(
                  future: _sessionsFor(selectedMeeting, data),
                  builder: (context, sessionSnapshot) {
                    if (sessionSnapshot.connectionState != ConnectionState.done) {
                      return const _SessionSummaryLoading();
                    }
                    if (sessionSnapshot.hasError) {
                      return _SessionMiniError(
                        onRetry: () => setState(() {
                          _sessionFutures.remove(selectedMeeting.meetingKey);
                        }),
                      );
                    }

                    final sessions = sessionSnapshot.data ?? const <Session>[];
                    final practice = sessions
                        .where((s) => s.type.toLowerCase().contains('practice'))
                        .toList();
                    final qualifying = sessions
                        .where((s) => s.type.toLowerCase().contains('qualifying'))
                        .toList();
                    final races = sessions
                        .where(
                          (s) =>
                              s.type.toLowerCase() == 'race' ||
                              s.name.toLowerCase() == 'race',
                        )
                        .toList();

                    if (sessions.isEmpty) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: f1Card(),
                        child: Text(
                          'Jadwal sesi belum tersedia.',
                          style: AppText.caption(),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        if (practice.isNotEmpty)
                          _WeekendSummaryRow(
                            icon: Icons.speed_rounded,
                            title: practice.length > 1
                                ? 'Latihan 1–${practice.length}'
                                : practice.first.name,
                            subtitle: practice.length > 1
                                ? '${sessionTime(practice.first.dateStart)} · ${practice.length} sesi'
                                : sessionTime(practice.first.dateStart),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SessionResultScreen(
                                  meeting: selectedMeeting,
                                  session: practice.last,
                                  round: selectedRound,
                                  total: data.meetings.length,
                                ),
                              ),
                            ),
                          ),
                        if (qualifying.isNotEmpty) ...[
                          if (practice.isNotEmpty) const SizedBox(height: 6),
                          _WeekendSummaryRow(
                            icon: Icons.timer_outlined,
                            title: qualifying.last.name,
                            subtitle: sessionTime(qualifying.last.dateStart),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SessionResultScreen(
                                  meeting: selectedMeeting,
                                  session: qualifying.last,
                                  round: selectedRound,
                                  total: data.meetings.length,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (races.isNotEmpty) ...[
                          if (practice.isNotEmpty || qualifying.isNotEmpty)
                            const SizedBox(height: 6),
                          _WeekendSummaryRow(
                            icon: Icons.sports_score_outlined,
                            title: 'Race',
                            subtitle: sessionTime(races.last.dateStart),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SessionResultScreen(
                                  meeting: selectedMeeting,
                                  session: races.last,
                                  round: selectedRound,
                                  total: data.meetings.length,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                SectionHeading(
                  title: 'Podium terakhir',
                  action: 'Hasil lengkap',
                  onAction: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SessionResultScreen(
                        meeting: data.resultMeeting,
                        session: data.resultRace,
                        round: resultRound,
                        total: data.meetings.length,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${data.resultMeeting.name} · ${shortDate(data.resultMeeting.dateEnd)}',
                  style: AppText.caption(),
                ),
                const SizedBox(height: 10),
                if (podium.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: f1Card(),
                    child: Text(
                      'Hasil podium belum tersedia untuk musim $_year.',
                      style: AppText.caption(),
                    ),
                  )
                else
                  ...podium.map(
                    (result) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ClassificationRow(
                        position: result.position,
                        driver: data.resultDrivers[result.driverNumber],
                        rightTop: result.position == 1
                            ? 'Pemenang'
                            : gapText(result.gapToLeader),
                      ),
                    ),
                  ),
                const SizedBox(height: 4),
              ],
            );
          },
        ),
      );
}

class _ScheduleQuickCard extends StatelessWidget {
  final int reminderCount;
  final String zone;
  final VoidCallback onTap;
  const _ScheduleQuickCard({
    required this.reminderCount,
    required this.zone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: f1Card(radius: 12),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.notifications_active_outlined,
                    size: 18, color: AppColors.red),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Jadwal, Pengingat & Cuaca', style: AppText.label()),
                    const SizedBox(height: 2),
                    Text(
                      reminderCount > 0
                          ? '$reminderCount pengingat aktif · Zona $zone'
                          : 'Hitung mundur sesi & cuaca sirkuit · $zone',
                      style: AppText.caption(),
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

class _WeekendSummaryRow extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const _WeekendSummaryRow({
    required this.icon,
    required this.title,
    required this.subtitle,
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
                child: Icon(icon, color: AppColors.red, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.label()),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppText.caption(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.muted,
                size: 20,
              ),
            ],
          ),
        ),
      );
}

class _SessionSummaryLoading extends StatelessWidget {
  const _SessionSummaryLoading();
  @override
  Widget build(BuildContext context) => Column(
        children: List.generate(
          3,
          (index) => Container(
            height: 68,
            margin: EdgeInsets.only(bottom: index == 2 ? 0 : 6),
            decoration: f1Card(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 110,
                        height: 11,
                        decoration: BoxDecoration(
                          color: AppColors.surface2,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 170,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppColors.surface2,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _SessionMiniError extends StatelessWidget {
  final VoidCallback onRetry;
  const _SessionMiniError({required this.onRetry});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: f1Card(),
        child: Row(
          children: [
            const Icon(Icons.refresh_rounded, color: AppColors.red),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Sesi belum berhasil dimuat.',
                style: AppText.caption(),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      );
}

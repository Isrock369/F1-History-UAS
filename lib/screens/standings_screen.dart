import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../models/openf1_models.dart';
import '../services/openf1_service.dart';
import '../widgets/f1_widgets.dart';

class StandingsData {
  final List<Meeting> meetings;
  final Session race;
  final List<DriverStanding> drivers;
  final Map<int, Driver> driverInfo;
  final List<TeamStanding> teams;
  const StandingsData(this.meetings, this.race, this.drivers, this.driverInfo, this.teams);
}

class StandingsScreen extends StatefulWidget {
  const StandingsScreen({super.key});
  @override
  State<StandingsScreen> createState() => _StandingsScreenState();
}

class _StandingsScreenState extends State<StandingsScreen> {
  late int _year;
  late Future<StandingsData> future;

  @override
  void initState() {
    super.initState();
    _year = SeasonNav.year.value;
    future = load();
    SeasonNav.year.addListener(_onSeasonChanged);
  }

  @override
  void dispose() {
    SeasonNav.year.removeListener(_onSeasonChanged);
    super.dispose();
  }

  void _onSeasonChanged() {
    final next = SeasonNav.year.value;
    if (!mounted || next == _year) return;
    setState(() {
      _year = next;
      future = load();
    });
  }

  Future<StandingsData> load() async {
    final meetings = await openF1.meetings(_year);
    if (meetings.isEmpty) throw OpenF1Exception('Musim $_year tidak tersedia.');

    final completed = meetings.where((m) => m.dateEnd.isBefore(DateTime.now())).toList();
    final target = completed.isNotEmpty ? completed.last : meetings.first;
    final sessions = await openF1.sessions(target.meetingKey);
    final races = sessions.where((s) => s.type.toLowerCase() == 'race' || s.name.toLowerCase() == 'race').toList();
    if (races.isEmpty) throw const OpenF1Exception('Race session belum tersedia.');
    final race = races.last;

    final driverStandings = await openF1.driverStandings(race.sessionKey);
    final drivers = await openF1.drivers(race.sessionKey);
    final teams = await openF1.teamStandings(race.sessionKey);
    return StandingsData(meetings, race, driverStandings, drivers, teams);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(
          children: [
            const TabBackHeader('Klasemen'),
            Expanded(
              child: FutureBuilder<StandingsData>(
                future: future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const LoadingState('Memuat klasemen...');
                  }
                  if (snapshot.hasError) {
                    return ErrorState(error: snapshot.error, onRetry: () => setState(() => future = load()));
                  }

                  final data = snapshot.data!;
                  if (data.drivers.isEmpty) {
                    return EmptyState('Klasemen musim $_year belum tersedia.');
                  }
                  final completed = data.meetings.where((m) => m.dateEnd.isBefore(DateTime.now())).length;
                  final top = data.drivers.take(6).toList();
                  final latestIndex = completed > 0 ? completed - 1 : 0;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    children: [
                      SeasonSummary(year: _year, completed: completed, total: data.meetings.length),
                      const SizedBox(height: 18),
                      SectionHeading(
                        title: 'Klasemen Pembalap',
                        action: 'Konstruktor',
                        onAction: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ConstructorStandingsScreen(year: _year, data: data)),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text('Setelah ${data.meetings[latestIndex].name}.', style: AppText.caption()),
                      const SizedBox(height: 12),
                      ...top.map(
                        (standing) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ClassificationRow(
                            position: standing.positionCurrent,
                            driver: data.driverInfo[standing.driverNumber],
                            rightTop: '${compactNumber(standing.pointsCurrent)} poin',
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const _Legend(AppColors.gold, 'P1'),
                          const SizedBox(width: 8),
                          const _Legend(AppColors.silver, 'P2'),
                          const SizedBox(width: 8),
                          const _Legend(AppColors.bronze, 'P3'),
                        ],
                      ),
                      const SizedBox(height: 16),
                      PrimaryButton(
                        text: 'Lihat klasemen lengkap',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => FullStandingsScreen(year: _year, data: data)),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend(this.color, this.text);
  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 5),
          Text(text, style: AppText.caption()),
        ],
      );
}

class FullStandingsScreen extends StatelessWidget {
  final int year;
  final StandingsData data;
  const FullStandingsScreen({super.key, required this.year, required this.data});

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: const AppBottomNav(active: ShellTab.standings, nested: true),
        body: SafeArea(
          child: Column(
            children: [
              const ScreenBackHeader('Klasemen Lengkap'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    Text('Klasemen Pembalap', style: AppText.titleMedium()),
                    const SizedBox(height: 4),
                    Text('Musim $year', style: AppText.caption()),
                    const SizedBox(height: 12),
                    ...data.drivers.map(
                      (standing) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ClassificationRow(
                          position: standing.positionCurrent,
                          driver: data.driverInfo[standing.driverNumber],
                          rightTop: '${compactNumber(standing.pointsCurrent)} PTS',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class ConstructorStandingsScreen extends StatelessWidget {
  final int year;
  final StandingsData data;
  const ConstructorStandingsScreen({super.key, required this.year, required this.data});

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: const AppBottomNav(active: ShellTab.standings, nested: true),
        body: SafeArea(
          child: Column(
            children: [
              const ScreenBackHeader('Klasemen Konstruktor'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  children: [
                    Text('Klasemen Konstruktor', style: AppText.titleMedium()),
                    const SizedBox(height: 4),
                    Text('Musim $year', style: AppText.caption()),
                    const SizedBox(height: 12),
                    ...data.teams.map(
                      (team) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: f1Card(),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 38,
                                child: Text('P${team.positionCurrent}', style: AppText.label(positionColor(team.positionCurrent))),
                              ),
                              Container(
                                width: 4,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: positionColor(team.positionCurrent),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(team.teamName, style: AppText.label())),
                              Text(
                                '${compactNumber(team.pointsCurrent)} poin',
                                style: AppText.label(team.positionCurrent == 1 ? AppColors.gold : AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

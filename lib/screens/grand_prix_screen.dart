import 'package:flutter/material.dart';
import '../core/app_settings.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../models/openf1_models.dart';
import '../services/openf1_service.dart';
import '../widgets/f1_widgets.dart';
import 'grand_prix_detail_screen.dart';

class GrandPrixScreen extends StatefulWidget {
  const GrandPrixScreen({super.key});
  @override
  State<GrandPrixScreen> createState() => _GrandPrixScreenState();
}

class _GrandPrixScreenState extends State<GrandPrixScreen> {
  late int _year;
  late Future<List<Meeting>> _future;

  @override
  void initState() {
    super.initState();
    _year = SeasonNav.year.value;
    _future = openF1.meetings(_year);
    SeasonNav.year.addListener(_onGlobalYearChanged);
    AppSettings.timeZoneMode.addListener(_onTimeZoneChanged);
  }

  @override
  void dispose() {
    SeasonNav.year.removeListener(_onGlobalYearChanged);
    AppSettings.timeZoneMode.removeListener(_onTimeZoneChanged);
    super.dispose();
  }

  void _onTimeZoneChanged() {
    if (mounted) setState(() {});
  }

  void _onGlobalYearChanged() {
    final next = SeasonNav.year.value;
    if (!mounted || next == _year) return;
    setState(() {
      _year = next;
      _future = openF1.meetings(_year);
    });
  }

  void _selectYear(int? value) {
    if (value == null || value == _year) return;
    // Update lokal langsung agar dropdown terasa responsif, kemudian siarkan
    // season yang sama ke Beranda dan Klasemen.
    setState(() {
      _year = value;
      _future = openF1.meetings(_year);
    });
    if (SeasonNav.year.value != value) SeasonNav.year.value = value;
  }

  void _reload() => setState(() => _future = openF1.meetings(_year));

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Brand(),
                        const SizedBox(height: 2),
                        Text('Grand Prix', style: AppText.titleLarge()),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _year,
                        dropdownColor: AppColors.surface2,
                        style: AppText.label(),
                        icon: const Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.text,
                          size: 18,
                        ),
                        items: SeasonNav.availableYears
                            .map(
                              (y) => DropdownMenuItem<int>(
                                value: y,
                                child: Text('$y'),
                              ),
                            )
                            .toList(),
                        onChanged: _selectYear,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Meeting>>(
                key: ValueKey('grand-prix-$_year'),
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return LoadingState('Memuat kalender $_year...');
                  }
                  if (snapshot.hasError) {
                    return ErrorState(error: snapshot.error, onRetry: _reload);
                  }
                  final meetings = snapshot.data ?? [];
                  if (meetings.isEmpty) {
                    return EmptyState('Kalender Grand Prix $_year tidak tersedia.');
                  }

                  final now = DateTime.now().toUtc();
                  Meeting featured = meetings.last;
                  final upcoming = meetings.where((m) => m.dateEnd.isAfter(now)).toList();
                  if (upcoming.isNotEmpty && _year == DateTime.now().year) {
                    featured = upcoming.first;
                  } else {
                    // Untuk musim lama, tampilkan race terakhir agar perubahan
                    // tahun terlihat jelas dan tidak selalu Monaco.
                    featured = meetings.last;
                  }
                  final featuredRound = meetings.indexOf(featured) + 1;

                  return ListView(
                    key: PageStorageKey('grand-prix-list-$_year'),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    children: [
                      Text(
                        '${meetings.length} seri · Musim $_year',
                        style: AppText.caption(),
                      ),
                      const SizedBox(height: 12),
                      FeaturedMeetingCard(
                        meeting: featured,
                        round: featuredRound,
                        total: meetings.length,
                        badge: 'SOROTAN MUSIM $_year',
                        accent: meetingAccentColor(featured.countryCode),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GrandPrixDetailScreen(
                              meeting: featured,
                              round: featuredRound,
                              total: meetings.length,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      SectionHeading(
                        title: 'Kalender $_year',
                        action: '${meetings.length} ronde',
                      ),
                      const SizedBox(height: 10),
                      ...List.generate(meetings.length, (i) {
                        final meeting = meetings[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: MeetingRow(
                            meeting: meeting,
                            round: i + 1,
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GrandPrixDetailScreen(
                                  meeting: meeting,
                                  round: i + 1,
                                  total: meetings.length,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      Text(
                        'Pilih Grand Prix untuk melihat detail dan hasil sesi.',
                        style: AppText.caption(),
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

import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/circuits.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../models/openf1_models.dart';
import '../models/weather_models.dart';
import '../services/location_service.dart';
import '../services/reminder_service.dart';
import '../services/schedule_repository.dart';
import '../services/weather_service.dart';
import '../widgets/f1_widgets.dart';
import '../widgets/weather_widgets.dart';
import 'circuit_weather_screen.dart';
import 'grand_prix_detail_screen.dart';
import 'notification_settings_screen.dart';

/// UAS: halaman khusus Jadwal & Pengingat dinamis dengan penyesuaian lokasi/zona
/// waktu, hitung mundur sesi, prakiraan cuaca sirkuit, dan notifikasi lokal.
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  late Future<ScheduleData> _future;
  Timer? _ticker;
  DateTime _now = DateTime.now();

  String _categoryFilter = 'all';
  bool _locating = false;

  int? _forecastMeetingKey;
  List<ForecastHour> _forecastHours = const [];
  bool _forecastLoading = false;
  String? _forecastError;

  @override
  void initState() {
    super.initState();
    _future = _loadSchedule();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    AppSettings.timeZoneMode.addListener(_refreshUi);
    AppSettings.userLocation.addListener(_refreshUi);
    AppSettings.reminderLead.addListener(_refreshUi);
    reminders.entries.addListener(_refreshUi);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    AppSettings.timeZoneMode.removeListener(_refreshUi);
    AppSettings.userLocation.removeListener(_refreshUi);
    AppSettings.reminderLead.removeListener(_refreshUi);
    reminders.entries.removeListener(_refreshUi);
    super.dispose();
  }

  void _refreshUi() {
    if (mounted) setState(() {});
  }

  Future<ScheduleData> _loadSchedule() async {
    final data = await scheduleRepository.load();
    final next = data.next;
    if (next != null) {
      unawaited(_loadNextForecast(next.meeting, data.upcoming));
    }
    return data;
  }

  Future<void> _loadNextForecast(Meeting meeting, List<ScheduledSession> upcoming) async {
    if (_forecastMeetingKey == meeting.meetingKey && _forecastHours.isNotEmpty) return;
    _forecastMeetingKey = meeting.meetingKey;
    if (!weatherService.canForecast(meeting.dateStart, meeting.dateEnd)) {
      if (mounted) {
        setState(() {
          _forecastHours = const [];
          _forecastLoading = false;
          _forecastError = null;
        });
      }
      await reminders.syncAuto(upcoming);
      return;
    }

    if (mounted) {
      setState(() {
        _forecastLoading = true;
        _forecastError = null;
      });
    }

    try {
      final hours = await weatherService.meetingForecast(meeting);
      final forecastMap = <int, String>{};
      for (final s in upcoming) {
        if (s.meeting.meetingKey != meeting.meetingKey) continue;
        final h = forecastAt(hours, s.session.dateStart);
        if (h != null) forecastMap[s.session.sessionKey] = h.shortText;
      }

      // Evaluasi peringatan cuaca untuk sesi Race atau sesi berikutnya.
      final targetSession = upcoming.firstWhere(
        (s) => s.meeting.meetingKey == meeting.meetingKey && s.session.category == SessionCategory.race,
        orElse: () => upcoming.first,
      );
      final targetHour = forecastAt(hours, targetSession.session.dateStart);
      if (targetHour != null) {
        final alerts = assessForecast(targetHour);
        if (alerts.isNotEmpty) {
          await reminders.maybeWeatherAlert(
            meetingKey: meeting.meetingKey,
            meetingName: meeting.name,
            sessionName: targetSession.session.name,
            alerts: alerts,
          );
        }
      }

      await reminders.syncAuto(upcoming, forecasts: forecastMap);
      if (mounted) {
        setState(() {
          _forecastHours = hours;
          _forecastLoading = false;
        });
      }
    } catch (e) {
      await reminders.syncAuto(upcoming);
      if (mounted) {
        setState(() {
          _forecastError = e.toString();
          _forecastLoading = false;
        });
      }
    }
  }

  void _reload() {
    _forecastMeetingKey = null;
    _forecastHours = const [];
    setState(() => _future = _loadSchedule());
  }

  Future<void> _detectLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    final res = await locationService.detectCurrentLocation();
    if (!mounted) return;
    setState(() => _locating = false);

    SnackBarAction? action;
    if (res.status == LocationStatus.serviceDisabled) {
      action = SnackBarAction(
        label: 'Aktifkan',
        textColor: AppColors.red,
        onPressed: locationService.openLocationSettings,
      );
    } else if (res.status == LocationStatus.deniedForever) {
      action = SnackBarAction(
        label: 'Pengaturan',
        textColor: AppColors.red,
        onPressed: locationService.openAppSettings,
      );
    }
    _showSnack(res.message, action: action);
  }

  Future<void> _toggleReminder(ScheduledSession item, {ForecastHour? forecast}) async {
    final key = item.session.sessionKey;
    if (reminders.isScheduled(key)) {
      await reminders.remove(key);
      if (!mounted) return;
      _showSnack('Pengingat ${item.session.name} dimatikan.');
      return;
    }

    final allowed = await reminders.requestPermission();
    if (!mounted) return;
    if (!allowed) {
      _showSnack(
        'Izin notifikasi diperlukan untuk mengaktifkan pengingat.',
        action: SnackBarAction(
          label: 'Pengaturan',
          textColor: AppColors.red,
          onPressed: reminders.openSystemSettings,
        ),
      );
      return;
    }

    final entry = ReminderEntry.fromScheduled(item, forecast: forecast?.shortText);
    await reminders.add(entry);
    if (!mounted) return;
    final lead = AppSettings.reminderLead.value;
    final at = ReminderService.reminderTime(entry.startUtc, lead);
    _showSnack(
      'Pengingat ${item.session.name} aktif ($lead mnt sebelum · ${clockText(at)} ${zoneLabel(at)}).',
    );
  }

  Future<void> _sendQuickTest() async {
    final allowed = await reminders.requestPermission();
    if (!mounted) return;
    if (!allowed) {
      _showSnack('Izin notifikasi belum diberikan.');
      return;
    }
    await reminders.showTest();
    if (!mounted) return;
    _showSnack('Notifikasi uji telah dikirim ke perangkat.');
  }

  void _showSnack(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surface2,
          content: Text(message, style: AppText.body()),
          action: action,
        ),
      );
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()),
    );
  }

  void _openWeather(Meeting meeting, int round, int total) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CircuitWeatherScreen(
          meeting: meeting,
          round: round,
          total: total,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeReminders = reminders.entries.value.length;
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Brand(),
                      const SizedBox(height: 2),
                      Text('Jadwal & Pengingat', style: AppText.titleLarge()),
                    ],
                  ),
                ),
                _HeaderIconButton(
                  icon: Icons.refresh_rounded,
                  tooltip: 'Segarkan jadwal',
                  onTap: _reload,
                ),
                const SizedBox(width: 8),
                _HeaderIconButton(
                  icon: Icons.tune_rounded,
                  tooltip: 'Pengaturan notifikasi & lokasi',
                  badge: activeReminders > 0 ? '$activeReminders' : null,
                  onTap: _openSettings,
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<ScheduleData>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingState('Memuat jadwal balapan...');
                }
                if (snapshot.hasError) {
                  return ErrorState(error: snapshot.error, onRetry: _reload);
                }

                final data = snapshot.data!;
                final next = data.next;
                final userLoc = AppSettings.userLocation.value;

                final filteredUpcoming = _categoryFilter == 'all'
                    ? data.upcoming
                    : data.upcoming.where((s) => s.session.category == _categoryFilter).toList();

                final grouped = <(Meeting, List<ScheduledSession>)>[];
                for (final item in filteredUpcoming) {
                  if (grouped.isEmpty || grouped.last.$1.meetingKey != item.meeting.meetingKey) {
                    grouped.add((item.meeting, [item]));
                  } else {
                    grouped.last.$2.add(item);
                  }
                }

                return RefreshIndicator(
                  color: AppColors.red,
                  backgroundColor: AppColors.surface,
                  onRefresh: () async {
                    _reload();
                    await _future;
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      if (data.fromCache) ...[
                        _OfflineCacheBanner(fetchedAt: data.fetchedAt),
                        const SizedBox(height: 12),
                      ],
                      _LocationAndTimezoneCard(
                        userLoc: userLoc,
                        nextMeeting: next?.meeting,
                        locating: _locating,
                        onDetectLocation: _detectLocation,
                      ),
                      const SizedBox(height: 14),
                      if (next == null)
                        _OffSeasonCard(
                          season: data.season,
                          onOpenArchive: () => ShellNav.index.value = ShellTab.grandPrix,
                        )
                      else ...[
                        _NextSessionHero(
                          item: next,
                          now: _now,
                          round: _roundOf(data.meetings, next.meeting),
                          total: data.meetings.length,
                          userLoc: userLoc,
                          forecast: forecastAt(_forecastHours, next.session.dateStart),
                          forecastLoading: _forecastLoading,
                          forecastError: _forecastError,
                          isReminded: reminders.isScheduled(next.session.sessionKey),
                          onToggleReminder: () => _toggleReminder(
                            next,
                            forecast: forecastAt(_forecastHours, next.session.dateStart),
                          ),
                          onOpenWeather: () => _openWeather(
                            next.meeting,
                            _roundOf(data.meetings, next.meeting),
                            data.meetings.length,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _ReminderControlStrip(
                          activeCount: activeReminders,
                          leadMinutes: AppSettings.reminderLead.value,
                          onOpenSettings: _openSettings,
                          onSendTest: _sendQuickTest,
                        ),
                        const SizedBox(height: 18),
                        SectionHeading(
                          title: 'Jadwal Mendatang',
                          action: '${filteredUpcoming.length} sesi',
                        ),
                        const SizedBox(height: 8),
                        _CategoryFilterBar(
                          selected: _categoryFilter,
                          onSelected: (v) => setState(() => _categoryFilter = v),
                        ),
                        const SizedBox(height: 12),
                        if (grouped.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: f1Card(),
                            child: Text(
                              'Tidak ada sesi mendatang pada kategori ${SessionCategory.label(_categoryFilter)}.',
                              style: AppText.caption(),
                              textAlign: TextAlign.center,
                            ),
                          )
                        else
                          ...grouped.map((group) {
                            final meeting = group.$1;
                            final sessions = group.$2;
                            final round = _roundOf(data.meetings, meeting);
                            final isForecasted = meeting.meetingKey == _forecastMeetingKey &&
                                _forecastHours.isNotEmpty;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _MeetingScheduleGroup(
                                meeting: meeting,
                                round: round,
                                total: data.meetings.length,
                                sessions: sessions,
                                userLoc: userLoc,
                                forecastHours: isForecasted ? _forecastHours : const [],
                                onOpenDetail: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => GrandPrixDetailScreen(
                                      meeting: meeting,
                                      round: round,
                                      total: data.meetings.length,
                                    ),
                                  ),
                                ),
                                onOpenWeather: () => _openWeather(
                                  meeting,
                                  round,
                                  data.meetings.length,
                                ),
                                onToggleReminder: (s, f) => _toggleReminder(s, forecast: f),
                              ),
                            );
                          }),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  int _roundOf(List<Meeting> meetings, Meeting target) {
    final idx = meetings.indexWhere((m) => m.meetingKey == target.meetingKey);
    return idx >= 0 ? idx + 1 : 1;
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final String? badge;
  final VoidCallback onTap;
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: f1Card(radius: 14),
                child: Icon(icon, color: AppColors.text, size: 20),
              ),
              if (badge != null)
                Positioned(
                  right: -3,
                  top: -3,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.red,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(badge!, style: AppText.mono(10)),
                  ),
                ),
            ],
          ),
        ),
      );
}

class _OfflineCacheBanner extends StatelessWidget {
  final DateTime fetchedAt;
  const _OfflineCacheBanner({required this.fetchedAt});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFF9800).withValues(alpha: .12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFF9800).withValues(alpha: .40)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_rounded, color: Color(0xFFFF9800), size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Menampilkan jadwal tersimpan (${shortDate(fetchedAt)} ${clockText(fetchedAt)}). Tarik ke bawah untuk menyegarkan.',
                style: AppText.caption(AppColors.text),
              ),
            ),
          ],
        ),
      );
}

class _LocationAndTimezoneCard extends StatelessWidget {
  final UserLocation? userLoc;
  final Meeting? nextMeeting;
  final bool locating;
  final VoidCallback onDetectLocation;

  const _LocationAndTimezoneCard({
    required this.userLoc,
    required this.nextMeeting,
    required this.locating,
    required this.onDetectLocation,
  });

  @override
  Widget build(BuildContext context) {
    final mode = AppSettings.timeZoneMode.value;
    final tzId = AppSettings.deviceTimeZoneId.isEmpty ? 'Perangkat' : AppSettings.deviceTimeZoneId;
    final activeZone = '${zoneLabel()} (${offsetLabel(displayOffset(DateTime.now()))})';
    final nearest = userLoc == null ? null : nearestCircuit(userLoc!.latitude, userLoc!.longitude);
    final nextDist = nextMeeting == null ? null : circuitDistanceLabel(userLoc, nextMeeting!.circuitKey);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: f1Card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.red.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.public_rounded, color: AppColors.red, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Zona Waktu Dinamis · $activeZone', style: AppText.label()),
                    const SizedBox(height: 2),
                    Text(
                      mode == TimeZoneMode.device
                          ? 'Mengikuti lokasi perangkat ($tzId)'
                          : 'Mode manual: ${mode.label}',
                      style: AppText.caption(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: TimeZoneMode.values.map((m) {
              final selected = m == mode;
              final short = switch (m) {
                TimeZoneMode.device => 'Otomatis',
                TimeZoneMode.wib => 'WIB',
                TimeZoneMode.wita => 'WITA',
                TimeZoneMode.wit => 'WIT',
              };
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: m == TimeZoneMode.values.last ? 0 : 6),
                  child: InkWell(
                    onTap: () => AppSettings.setTimeZoneMode(m),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? AppColors.red : AppColors.surface2,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: selected ? AppColors.red : AppColors.border),
                      ),
                      child: Text(
                        short,
                        style: AppText.caption(selected ? AppColors.text : AppColors.muted)
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                userLoc == null ? Icons.location_searching_rounded : Icons.my_location_rounded,
                size: 18,
                color: userLoc == null ? AppColors.muted : const Color(0xFF42A5F5),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: userLoc == null
                    ? Text(
                        'Aktifkan lokasi GPS untuk jarak ke sirkuit F1 terdekat.',
                        style: AppText.caption(),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nextDist != null
                                ? '${nextMeeting!.circuitShortName}: $nextDist'
                                : 'Sirkuit terdekat: ${nearest!.circuit.name} (${thousands(nearest.km)} km)',
                            style: AppText.caption(AppColors.text),
                          ),
                          Text(
                            'Sirkuit terdekat: ${nearest!.circuit.name} · ${thousands(nearest.km)} km',
                            style: AppText.caption(),
                          ),
                        ],
                      ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: locating ? null : onDetectLocation,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surface2,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: locating
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
                        )
                      : Text(
                          userLoc == null ? 'Deteksi' : 'Perbarui',
                          style: AppText.caption(AppColors.text),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NextSessionHero extends StatelessWidget {
  final ScheduledSession item;
  final DateTime now;
  final int round, total;
  final UserLocation? userLoc;
  final ForecastHour? forecast;
  final bool forecastLoading;
  final String? forecastError;
  final bool isReminded;
  final VoidCallback onToggleReminder;
  final VoidCallback onOpenWeather;

  const _NextSessionHero({
    required this.item,
    required this.now,
    required this.round,
    required this.total,
    required this.userLoc,
    required this.forecast,
    required this.forecastLoading,
    required this.forecastError,
    required this.isReminded,
    required this.onToggleReminder,
    required this.onOpenWeather,
  });

  @override
  Widget build(BuildContext context) {
    final s = item.session;
    final m = item.meeting;
    final isLive = s.isLive(now);
    final remaining = s.dateStart.toUtc().difference(now.toUtc());
    final alerts = forecast == null ? const <WeatherAlert>[] : assessForecast(forecast!);
    final dist = circuitDistanceLabel(userLoc, m.circuitKey);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.red.withValues(alpha: .55)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.red.withValues(alpha: .16),
            AppColors.surface,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.red,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isLive ? 'SEDANG BERLANGSUNG' : 'SESI BERIKUTNYA',
                  style: AppText.overline(AppColors.text),
                ),
              ),
              const Spacer(),
              Text(
                'RONDE ${round.toString().padLeft(2, '0')} / $total',
                style: AppText.overline(AppColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('${s.name} · ${m.name}', style: AppText.titleMedium()),
          const SizedBox(height: 4),
          Text(
            '${m.circuitShortName}, ${m.location}${dist == null ? '' : ' · $dist'}',
            style: AppText.caption(),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: f1Card(radius: 12, color: AppColors.bg.withValues(alpha: .65)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isLive ? 'SESI AKTIF' : 'HITUNG MUNDUR',
                        style: AppText.overline(AppColors.muted),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isLive ? 'LIVE' : countdownText(remaining),
                        style: AppText.mono(24, color: isLive ? AppColors.red : AppColors.text),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isLive ? 'Sedang berjalan' : relativeText(s.dateStart, now),
                      style: AppText.caption(AppColors.red),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${clockText(s.dateStart)} ${zoneLabel(s.dateStart)}',
                      style: AppText.mono(13, color: AppColors.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _TimeCompareBox(
                  label: 'WAKTUMU (${zoneLabel(s.dateStart)})',
                  value: sessionTime(s.dateStart),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TimeCompareBox(
                  label: 'WAKTU SIRKUIT',
                  value: circuitTime(s.dateStart, m.gmtOffset, withDay: true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (forecastLoading)
            Row(
              children: [
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.red),
                ),
                const SizedBox(width: 8),
                Text('Memuat prakiraan cuaca sirkuit...', style: AppText.caption()),
              ],
            )
          else if (forecast != null) ...[
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                WeatherChip.forecast(forecast!),
                WeatherChip(
                  icon: Icons.air_rounded,
                  color: AppColors.muted,
                  text: 'Angin ${forecast!.windSpeed.round()} km/j · Lembap ${forecast!.humidity.round()}%',
                ),
              ],
            ),
            if (alerts.isNotEmpty) ...[
              const SizedBox(height: 10),
              WeatherAlertCard(alert: alerts.first),
            ],
          ] else if (forecastError != null)
            Text('Prakiraan cuaca sementara tidak tersedia.', style: AppText.caption()),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: FilledButton.icon(
                    onPressed: onToggleReminder,
                    style: FilledButton.styleFrom(
                      backgroundColor: isReminded ? AppColors.surface2 : AppColors.red,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                        side: BorderSide(color: isReminded ? AppColors.red : Colors.transparent),
                      ),
                    ),
                    icon: Icon(
                      isReminded ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
                      size: 18,
                      color: isReminded ? AppColors.red : AppColors.text,
                    ),
                    label: Text(
                      isReminded ? 'Pengingat Aktif' : 'Ingatkan Saya',
                      style: AppText.caption(isReminded ? AppColors.red : AppColors.text)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: onOpenWeather,
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    backgroundColor: AppColors.surface2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.cloud_outlined, size: 18, color: AppColors.text),
                  label: Text('Cuaca', style: AppText.caption(AppColors.text)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeCompareBox extends StatelessWidget {
  final String label, value;
  const _TimeCompareBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: f1Card(radius: 10, color: AppColors.surface2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.overline(AppColors.muted).copyWith(fontSize: 9)),
            const SizedBox(height: 3),
            Text(value, style: AppText.caption(AppColors.text), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      );
}

class _ReminderControlStrip extends StatelessWidget {
  final int activeCount, leadMinutes;
  final VoidCallback onOpenSettings;
  final VoidCallback onSendTest;
  const _ReminderControlStrip({
    required this.activeCount,
    required this.leadMinutes,
    required this.onOpenSettings,
    required this.onSendTest,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: f1Card(radius: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.red.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.notifications_active_outlined, color: AppColors.red, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$activeCount pengingat aktif', style: AppText.label()),
                  const SizedBox(height: 2),
                  Text('Diingatkan $leadMinutes menit sebelum sesi', style: AppText.caption()),
                ],
              ),
            ),
            TextButton(
              onPressed: onSendTest,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.text,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('Tes'),
            ),
            TextButton(
              onPressed: onOpenSettings,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.red,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: const Text('Atur'),
            ),
          ],
        ),
      );
}

class _CategoryFilterBar extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;
  const _CategoryFilterBar({required this.selected, required this.onSelected});

  static const _options = [
    ('all', 'Semua'),
    (SessionCategory.race, 'Race'),
    (SessionCategory.sprint, 'Sprint'),
    (SessionCategory.qualifying, 'Kualifikasi'),
    (SessionCategory.practice, 'Latihan'),
  ];

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _options.map((o) {
            final on = o.$1 == selected;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => onSelected(o.$1),
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: on ? AppColors.red : AppColors.surface,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: on ? AppColors.red : AppColors.border),
                  ),
                  child: Text(
                    o.$2,
                    style: AppText.caption(on ? AppColors.text : AppColors.muted)
                        .copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
}

class _MeetingScheduleGroup extends StatelessWidget {
  final Meeting meeting;
  final int round, total;
  final List<ScheduledSession> sessions;
  final UserLocation? userLoc;
  final List<ForecastHour> forecastHours;
  final VoidCallback onOpenDetail;
  final VoidCallback onOpenWeather;
  final void Function(ScheduledSession, ForecastHour?) onToggleReminder;

  const _MeetingScheduleGroup({
    required this.meeting,
    required this.round,
    required this.total,
    required this.sessions,
    required this.userLoc,
    required this.forecastHours,
    required this.onOpenDetail,
    required this.onOpenWeather,
    required this.onToggleReminder,
  });

  @override
  Widget build(BuildContext context) {
    final dist = circuitDistanceLabel(userLoc, meeting.circuitKey);
    return Container(
      decoration: f1Card(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          InkWell(
            onTap: onOpenDetail,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.surface2,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: meeting.countryFlag.isNotEmpty
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.network(
                              meeting.countryFlag,
                              width: 30,
                              height: 20,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  Text(meeting.countryCode, style: AppText.caption(AppColors.text)),
                            ),
                          )
                        : Text(meeting.countryCode, style: AppText.caption(AppColors.text)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('RONDE ${round.toString().padLeft(2, '0')} · ${meeting.year}',
                            style: AppText.overline()),
                        const SizedBox(height: 2),
                        Text(meeting.name, style: AppText.label(), maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(
                          '${meeting.location} · ${dateRange(meeting.dateStart, meeting.dateEnd)}${dist == null ? '' : ' · $dist'}',
                          style: AppText.caption(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: onOpenWeather,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surface2,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.cloud_outlined, size: 15, color: Color(0xFF42A5F5)),
                          const SizedBox(width: 5),
                          Text('Cuaca', style: AppText.caption(AppColors.text)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          ...sessions.map((item) {
            final s = item.session;
            final active = reminders.isScheduled(s.sessionKey);
            final hour = forecastAt(forecastHours, s.dateStart);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.border, width: .6)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(s.name, style: AppText.label()),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.surface2,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                SessionCategory.label(s.category),
                                style: AppText.caption().copyWith(fontSize: 10),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(sessionTime(s.dateStart), style: AppText.caption(AppColors.text)),
                        const SizedBox(height: 2),
                        Text(
                          'Sirkuit: ${circuitTime(s.dateStart, meeting.gmtOffset)}',
                          style: AppText.caption(),
                        ),
                        if (hour != null) ...[
                          const SizedBox(height: 6),
                          WeatherChip.forecast(hour),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: active ? 'Matikan pengingat' : 'Aktifkan pengingat',
                    onPressed: () => onToggleReminder(item, hour),
                    style: IconButton.styleFrom(
                      backgroundColor:
                          active ? AppColors.red.withValues(alpha: .16) : AppColors.surface2,
                      side: BorderSide(color: active ? AppColors.red : AppColors.border),
                    ),
                    icon: Icon(
                      active ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
                      color: active ? AppColors.red : AppColors.muted,
                      size: 20,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _OffSeasonCard extends StatelessWidget {
  final int season;
  final VoidCallback onOpenArchive;
  const _OffSeasonCard({required this.season, required this.onOpenArchive});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(20),
        decoration: f1Card(),
        child: Column(
          children: [
            const Icon(Icons.event_available_rounded, color: AppColors.red, size: 40),
            const SizedBox(height: 12),
            Text('Semua seri musim $season telah selesai', style: AppText.titleMedium(), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              'Kalender musim berikutnya akan otomatis muncul di halaman ini setelah tersedia di API. Sementara itu, kamu bisa menelusuri arsip Grand Prix, cuaca historis, dan Race Control.',
              style: AppText.caption(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            PrimaryButton(text: 'Lihat Arsip Grand Prix', height: 44, onTap: onOpenArchive),
          ],
        ),
      );
}

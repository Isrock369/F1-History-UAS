import 'package:flutter/material.dart';

import '../core/app_settings.dart';
import '../core/circuits.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../core/theme.dart';
import '../services/location_service.dart';
import '../services/reminder_service.dart';
import '../widgets/f1_widgets.dart';

/// UAS: halaman pengaturan notifikasi pengingat, peringatan cuaca,
/// zona waktu dinamis, dan lokasi GPS pengguna.
class NotificationSettingsScreen extends StatefulWidget {
  final int navIndex;
  const NotificationSettingsScreen({super.key, this.navIndex = ShellTab.profile});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool? _notifEnabled;
  bool? _exactAlarmEnabled;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
    AppSettings.timeZoneMode.addListener(_refresh);
    AppSettings.reminderEnabled.addListener(_refresh);
    AppSettings.reminderLead.addListener(_refresh);
    AppSettings.autoTypes.addListener(_refresh);
    AppSettings.weatherAlerts.addListener(_refresh);
    AppSettings.userLocation.addListener(_refresh);
    reminders.entries.addListener(_refresh);
  }

  @override
  void dispose() {
    AppSettings.timeZoneMode.removeListener(_refresh);
    AppSettings.reminderEnabled.removeListener(_refresh);
    AppSettings.reminderLead.removeListener(_refresh);
    AppSettings.autoTypes.removeListener(_refresh);
    AppSettings.weatherAlerts.removeListener(_refresh);
    AppSettings.userLocation.removeListener(_refresh);
    reminders.entries.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _checkPermissions() async {
    final enabled = await reminders.notificationsEnabled();
    final exact = await reminders.canScheduleExact();
    if (!mounted) return;
    setState(() {
      _notifEnabled = enabled;
      _exactAlarmEnabled = exact;
    });
  }

  Future<void> _requestNotifPermission() async {
    final granted = await reminders.requestPermission();
    await _checkPermissions();
    if (!mounted) return;
    _snack(granted ? 'Izin notifikasi aktif.' : 'Izin notifikasi belum diaktifkan.');
  }

  Future<void> _toggleAutoReminder(bool value) async {
    if (value) {
      final granted = await reminders.requestPermission();
      await _checkPermissions();
      if (!granted) {
        if (!mounted) return;
        _snack('Aktifkan izin notifikasi terlebih dahulu.');
        return;
      }
    }
    await AppSettings.setReminderEnabled(value);
  }

  Future<void> _changeLead(int minutes) async {
    await AppSettings.setReminderLead(minutes);
    await reminders.rescheduleAll();
    if (!mounted) return;
    _snack('Waktu pengingat diubah ke $minutes menit sebelum sesi.');
  }

  Future<void> _toggleCategory(String category) async {
    final current = Set<String>.of(AppSettings.autoTypes.value);
    if (current.contains(category)) {
      current.remove(category);
    } else {
      current.add(category);
    }
    await AppSettings.setAutoTypes(current);
  }

  Future<void> _sendSessionTest() async {
    final ok = await reminders.requestPermission();
    await _checkPermissions();
    if (!mounted) return;
    if (!ok) {
      _snack('Izin notifikasi ditolak.');
      return;
    }
    await reminders.showTest();
    if (!mounted) return;
    _snack('Notifikasi uji pengingat sesi telah dikirim.');
  }

  Future<void> _sendWeatherTest() async {
    final ok = await reminders.requestPermission();
    await _checkPermissions();
    if (!mounted) return;
    if (!ok) {
      _snack('Izin notifikasi ditolak.');
      return;
    }
    await reminders.showTestWeatherAlert();
    if (!mounted) return;
    _snack('Notifikasi uji peringatan cuaca telah dikirim.');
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
        label: 'GPS',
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
    _snack(res.message, action: action);
  }

  void _snack(String msg, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surface2,
          content: Text(msg, style: AppText.body()),
          action: action,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final activeList = reminders.entries.value.values.toList()
      ..sort((a, b) => a.startUtc.compareTo(b.startUtc));
    final userLoc = AppSettings.userLocation.value;
    final nearest = userLoc == null ? null : nearestCircuit(userLoc.latitude, userLoc.longitude);
    final tzMode = AppSettings.timeZoneMode.value;
    final tzDevice = AppSettings.deviceTimeZoneId.isEmpty ? 'Perangkat' : AppSettings.deviceTimeZoneId;

    return Scaffold(
      bottomNavigationBar: AppBottomNav(active: widget.navIndex, nested: true),
      body: SafeArea(
        child: Column(
          children: [
            const ScreenBackHeader('Notifikasi & Lokasi'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  const SectionHeading(title: 'Status Izin Notifikasi'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: f1Card(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _notifEnabled == true
                                  ? Icons.check_circle_rounded
                                  : Icons.notifications_off_outlined,
                              color: _notifEnabled == true ? const Color(0xFF26A69A) : AppColors.red,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _notifEnabled == true
                                        ? 'Notifikasi perangkat aktif'
                                        : 'Izin notifikasi belum aktif',
                                    style: AppText.label(),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _exactAlarmEnabled == true
                                        ? 'Alarm presisi: aktif (tepat waktu).'
                                        : 'Alarm presisi: standar sistem (dapat diaktifkan di pengaturan).',
                                    style: AppText.caption(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _SmallActionButton(
                              label: 'Minta Izin',
                              icon: Icons.notifications_active_outlined,
                              primary: _notifEnabled != true,
                              onTap: _requestNotifPermission,
                            ),
                            if (_exactAlarmEnabled == false)
                              _SmallActionButton(
                                label: 'Alarm Presisi',
                                icon: Icons.alarm_rounded,
                                onTap: () async {
                                  await reminders.requestExactAlarms();
                                  await _checkPermissions();
                                },
                              ),
                            _SmallActionButton(
                              label: 'Pengaturan Sistem',
                              icon: Icons.settings_outlined,
                              onTap: reminders.openSystemSettings,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const SectionHeading(title: 'Pengingat Sesi & Cuaca'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: f1Card(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _ToggleRow(
                          title: 'Pengingat otomatis sesi baru',
                          subtitle: 'Jadwalkan pengingat otomatis saat jadwal dimuat.',
                          value: AppSettings.reminderEnabled.value,
                          onChanged: _toggleAutoReminder,
                        ),
                        const Divider(height: 20),
                        Text('Ingatkan sebelum sesi dimulai', style: AppText.label()),
                        const SizedBox(height: 8),
                        Row(
                          children: AppSettings.leadOptions.map((m) {
                            final selected = m == AppSettings.reminderLead.value;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                    right: m == AppSettings.leadOptions.last ? 0 : 6),
                                child: InkWell(
                                  onTap: () => _changeLead(m),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 9),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: selected ? AppColors.red : AppColors.surface2,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: selected ? AppColors.red : AppColors.border),
                                    ),
                                    child: Text(
                                      '$m mnt',
                                      style: AppText.caption(
                                              selected ? AppColors.text : AppColors.muted)
                                          .copyWith(fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const Divider(height: 20),
                        Text('Kategori sesi otomatis', style: AppText.label()),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: SessionCategory.all.map((cat) {
                            final on = AppSettings.autoTypes.value.contains(cat);
                            return InkWell(
                              onTap: () => _toggleCategory(cat),
                              borderRadius: BorderRadius.circular(99),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: on ? AppColors.red.withValues(alpha: .16) : AppColors.surface2,
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(color: on ? AppColors.red : AppColors.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      on ? Icons.check_rounded : Icons.add_rounded,
                                      size: 14,
                                      color: on ? AppColors.red : AppColors.muted,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      SessionCategory.label(cat),
                                      style: AppText.caption(on ? AppColors.text : AppColors.muted),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const Divider(height: 20),
                        _ToggleRow(
                          title: 'Peringatan cuaca ekstrem sirkuit',
                          subtitle: 'Kirim notifikasi saat prakiraan menunjukkan hujan lebat, panas tinggi, angin kencang, atau badai.',
                          value: AppSettings.weatherAlerts.value,
                          onChanged: (v) => AppSettings.setWeatherAlerts(v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionHeading(title: 'Uji Notifikasi'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: PrimaryButton(
                          text: 'Tes Pengingat',
                          height: 44,
                          onTap: _sendSessionTest,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: _sendWeatherTest,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.border),
                              backgroundColor: AppColors.surface,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: Text('Tes Cuaca', style: AppText.label()),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const SectionHeading(title: 'Zona Waktu & Lokasi Dinamis'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: f1Card(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Zona waktu tampilan jadwal', style: AppText.label()),
                        const SizedBox(height: 2),
                        Text('Zona perangkat terdeteksi: $tzDevice', style: AppText.caption()),
                        const SizedBox(height: 10),
                        ...TimeZoneMode.values.map((m) {
                          final on = m == tzMode;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: InkWell(
                              onTap: () => AppSettings.setTimeZoneMode(m),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: on ? AppColors.red.withValues(alpha: .12) : AppColors.surface2,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: on ? AppColors.red : AppColors.border),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      on ? Icons.radio_button_checked : Icons.radio_button_off,
                                      size: 18,
                                      color: on ? AppColors.red : AppColors.muted,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(m.label, style: AppText.body())),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        const Divider(height: 20),
                        Text('Lokasi GPS Pengguna', style: AppText.label()),
                        const SizedBox(height: 4),
                        if (userLoc == null)
                          Text(
                            'Belum ada lokasi tersimpan. Deteksi lokasi untuk menghitung jarak ke sirkuit F1.',
                            style: AppText.caption(),
                          )
                        else ...[
                          Text(
                            'Koordinat: ${userLoc.latitude.toStringAsFixed(4)}, ${userLoc.longitude.toStringAsFixed(4)}',
                            style: AppText.caption(AppColors.text),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Sirkuit F1 terdekat: ${nearest!.circuit.name} (${thousands(nearest.km)} km)',
                            style: AppText.caption(),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _SmallActionButton(
                              label: _locating
                                  ? 'Mendeteksi...'
                                  : (userLoc == null ? 'Deteksi Lokasi GPS' : 'Perbarui GPS'),
                              icon: Icons.my_location_rounded,
                              primary: true,
                              onTap: _locating ? null : _detectLocation,
                            ),
                            if (userLoc != null)
                              _SmallActionButton(
                                label: 'Hapus Lokasi',
                                icon: Icons.delete_outline_rounded,
                                onTap: () async {
                                  await AppSettings.setUserLocation(null);
                                  if (mounted) _snack('Lokasi tersimpan dihapus.');
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  SectionHeading(
                    title: 'Pengingat Terjadwal',
                    action: activeList.isNotEmpty ? 'Hapus semua' : '0 aktif',
                    onAction: activeList.isEmpty
                        ? null
                        : () async {
                            await reminders.clearAll();
                            if (mounted) _snack('Seluruh pengingat telah dibatalkan.');
                          },
                  ),
                  const SizedBox(height: 10),
                  if (activeList.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: f1Card(),
                      child: Text(
                        'Belum ada sesi yang diingatkan. Buka tab Jadwal lalu tekan ikon lonceng pada sesi yang ingin kamu ikuti.',
                        style: AppText.caption(),
                      ),
                    )
                  else
                    ...activeList.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: f1Card(radius: 14),
                            child: Row(
                              children: [
                                const Icon(Icons.notifications_active_rounded,
                                    color: AppColors.red, size: 20),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('${e.sessionName} · ${e.meetingName}',
                                          style: AppText.label(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 2),
                                      Text(sessionTime(e.startUtc), style: AppText.caption()),
                                      if (e.forecast != null) ...[
                                        const SizedBox(height: 2),
                                        Text('Cuaca: ${e.forecast}',
                                            style: AppText.caption(const Color(0xFF42A5F5))),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Batalkan pengingat',
                                  onPressed: () => reminders.remove(e.sessionKey),
                                  icon: const Icon(Icons.close_rounded,
                                      color: AppColors.muted, size: 18),
                                ),
                              ],
                            ),
                          ),
                        )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String title, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.label()),
                const SizedBox(height: 2),
                Text(subtitle, style: AppText.caption()),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Switch(
            value: value,
            activeThumbColor: AppColors.text,
            activeTrackColor: AppColors.red,
            onChanged: onChanged,
          ),
        ],
      );
}

class _SmallActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool primary;
  const _SmallActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: primary ? AppColors.red : AppColors.surface2,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: primary ? AppColors.red : AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: AppColors.text),
              const SizedBox(width: 6),
              Text(
                label,
                style: AppText.caption(AppColors.text).copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
}

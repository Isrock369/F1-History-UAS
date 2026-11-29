import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_info.dart';
import '../core/app_settings.dart';
import '../core/circuits.dart';
import '../core/formatters.dart';
import '../core/navigation.dart';
import '../core/teams.dart';
import '../core/theme.dart';
import '../services/reminder_service.dart';
import '../widgets/f1_widgets.dart';
import 'notification_settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final name = TextEditingController();
  String team = 'Ferrari';
  bool editing = false;

  @override
  void initState() {
    super.initState();
    load();
    AppSettings.timeZoneMode.addListener(_refreshUi);
    AppSettings.userLocation.addListener(_refreshUi);
    AppSettings.reminderLead.addListener(_refreshUi);
    reminders.entries.addListener(_refreshUi);
  }

  @override
  void dispose() {
    name.dispose();
    AppSettings.timeZoneMode.removeListener(_refreshUi);
    AppSettings.userLocation.removeListener(_refreshUi);
    AppSettings.reminderLead.removeListener(_refreshUi);
    reminders.entries.removeListener(_refreshUi);
    super.dispose();
  }

  void _refreshUi() {
    if (mounted) setState(() {});
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      name.text = prefs.getString('name') ?? 'Fans F1';
      team = prefs.getString('team') ?? 'Ferrari';
    });
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', name.text.trim().isEmpty ? 'Fans F1' : name.text.trim());
    await prefs.setString('team', team);
    if (!mounted) return;
    setState(() => editing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.surface2,
        content: Text('Profil berhasil disimpan', style: AppText.body()),
      ),
    );
  }

  void _openNotificationSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const NotificationSettingsScreen(navIndex: ShellTab.profile),
      ),
    );
  }

  void _showAboutSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Brand(),
              const SizedBox(height: 4),
              Text('Versi ${AppInfo.version} (${AppInfo.stage})', style: AppText.titleMedium()),
              const SizedBox(height: 8),
              Text(
                'Aplikasi informasi Formula 1 berbasis Flutter dan Dart. Pengembangan UAS menambahkan halaman Jadwal & Pengingat dinamis, zona waktu & lokasi GPS, prakiraan serta telemetri cuaca sirkuit, kronologi Race Control, dan notifikasi lokal.',
                style: AppText.body(AppColors.muted),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: f1Card(radius: 12, color: AppColors.surface2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('SUMBER DATA & PENYUSUN', style: AppText.overline(AppColors.muted)),
                    const SizedBox(height: 6),
                    Text('• Data balapan, sesi, cuaca historis & Race Control: OpenF1 API',
                        style: AppText.caption(AppColors.text)),
                    const SizedBox(height: 3),
                    Text('• Prakiraan cuaca lokasi sirkuit: Open-Meteo API',
                        style: AppText.caption(AppColors.text)),
                    const SizedBox(height: 3),
                    Text('• Penyusun: Moh. Isro\' Ridzaul Karim (240605110231)',
                        style: AppText.caption(AppColors.text)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeReminders = reminders.entries.value.length;
    final lead = AppSettings.reminderLead.value;
    final userLoc = AppSettings.userLocation.value;
    final locSubtitle = userLoc == null
        ? '${zoneLabel()} · GPS belum diaktifkan'
        : '${zoneLabel()} · Terdekat: ${nearestCircuit(userLoc.latitude, userLoc.longitude).circuit.name}';

    return SafeArea(
      child: Column(
        children: [
          const TabBackHeader('Profil'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              children: [
                const Brand(),
                const SizedBox(height: 4),
                Text('Profil Fans', style: AppText.titleLarge()),
                const SizedBox(height: 4),
                Text(
                  'Lengkapi identitas dan pilih tim favoritmu untuk mendapatkan pengalaman yang lebih relevan.',
                  style: AppText.caption(),
                ),
                const SizedBox(height: 16),
                _IdentityCard(
                  name: name,
                  team: team,
                  editing: editing,
                  onEdit: () => setState(() => editing = true),
                ),
                const SizedBox(height: 16),
                Text('Pilih tim favoritmu', style: AppText.titleMedium()),
                const SizedBox(height: 5),
                Text('Pilih satu tim yang kamu dukung.', style: AppText.caption()),
                const SizedBox(height: 10),
                GridView.builder(
                  itemCount: f1TeamChoices.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 1.48,
                  ),
                  itemBuilder: (_, i) {
                    final item = f1TeamChoices[i];
                    final selected = item.name == team;
                    return InkWell(
                      onTap: () => setState(() {
                        team = item.name;
                        editing = true;
                      }),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        decoration: f1Card(
                          radius: 14,
                          color: selected ? AppColors.red.withValues(alpha: .10) : AppColors.surface,
                        ).copyWith(
                          border: Border.all(color: selected ? AppColors.red : AppColors.border),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item.mark,
                              style: AppText.label(AppColors.text).copyWith(
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              item.name,
                              style: AppText.caption(selected ? AppColors.text : AppColors.muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                Text('Notifikasi & Lokasi', style: AppText.titleMedium()),
                const SizedBox(height: 10),
                _PreferenceTile(
                  icon: Icons.notifications_active_outlined,
                  title: 'Pengingat & Notifikasi',
                  subtitle: '$activeReminders aktif · $lead menit sebelum sesi',
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
                  onTap: _openNotificationSettings,
                ),
                const SizedBox(height: 8),
                _PreferenceTile(
                  icon: Icons.public_rounded,
                  title: 'Zona Waktu & Lokasi GPS',
                  subtitle: locSubtitle,
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
                  onTap: _openNotificationSettings,
                ),
                const SizedBox(height: 18),
                Text('Tentang aplikasi', style: AppText.titleMedium()),
                const SizedBox(height: 10),
                _PreferenceTile(
                  icon: Icons.info_outline_rounded,
                  title: 'Tentang F1 HISTORY',
                  subtitle: 'Versi ${AppInfo.version} (${AppInfo.stage}) · Informasi aplikasi.',
                  trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
                  onTap: _showAboutSheet,
                ),
                const SizedBox(height: 16),
                PrimaryButton(text: 'Simpan Perubahan', onTap: editing ? save : null),
                const SizedBox(height: 14),
                Text(
                  'F1 HISTORY adalah aplikasi fan-made untuk melihat jadwal, pengingat, cuaca sirkuit, hasil, dan klasemen Formula 1.',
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

class _IdentityCard extends StatelessWidget {
  final TextEditingController name;
  final String team;
  final bool editing;
  final VoidCallback onEdit;
  const _IdentityCard({
    required this.name,
    required this.team,
    required this.editing,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: f1Card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Identitas fans', style: AppText.label()),
                      const SizedBox(height: 2),
                      Text(
                        editing
                            ? 'Ada perubahan yang belum disimpan.'
                            : 'Profil tersimpan di perangkat ini.',
                        style: AppText.caption(),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.red.withValues(alpha: .10),
                      border: Border.all(color: AppColors.red),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text('Edit', style: AppText.caption(AppColors.red)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Namamu', style: AppText.caption(AppColors.text)),
            const SizedBox(height: 6),
            TextField(
              controller: name,
              enabled: editing,
              onChanged: (_) {},
              style: AppText.body(),
              decoration: InputDecoration(
                hintText: 'Masukkan namamu…',
                fillColor: AppColors.surface2,
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text('Tim favoritmu', style: AppText.caption(AppColors.text)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: f1Card(radius: 12, color: AppColors.surface2),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Icon(Icons.sports_motorsports_outlined,
                        color: AppColors.red, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(team, style: AppText.body()),
                        Text('Tim favorit tersimpan.', style: AppText.caption()),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle_outline_rounded, color: AppColors.muted, size: 18),
                ],
              ),
            ),
          ],
        ),
      );
}

class _PreferenceTile extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final Widget trailing;
  final VoidCallback? onTap;
  const _PreferenceTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: f1Card(),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.red, size: 20),
              ),
              const SizedBox(width: 12),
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
              trailing,
            ],
          ),
        ),
      );
}

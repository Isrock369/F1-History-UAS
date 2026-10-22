import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/app_info.dart';
import '../core/theme.dart';
import '../core/teams.dart';
import '../widgets/f1_widgets.dart';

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

  @override
  Widget build(BuildContext context) => SafeArea(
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
                            color: selected ? AppColors.red.withOpacity(.10) : AppColors.surface,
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
                              Text(item.name, style: AppText.caption(selected ? AppColors.text : AppColors.muted), maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Text('Tentang aplikasi', style: AppText.titleMedium()),
                  const SizedBox(height: 10),
                  const _PreferenceTile(
                    icon: Icons.info_outline_rounded,
                    title: 'Tentang F1 HISTORY',
                    subtitle: 'Versi ${AppInfo.version} · Informasi aplikasi.',
                    trailing: Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
                  ),
                  const SizedBox(height: 16),
                  PrimaryButton(text: 'Simpan Perubahan', onTap: editing ? save : null),
                  const SizedBox(height: 14),
                  Text(
                    'F1 HISTORY adalah aplikasi fan-made untuk melihat jadwal, hasil, dan klasemen Formula 1.',
                    style: AppText.caption(),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _IdentityCard extends StatelessWidget {
  final TextEditingController name;
  final String team;
  final bool editing;
  final VoidCallback onEdit;
  const _IdentityCard({required this.name, required this.team, required this.editing, required this.onEdit});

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
                      Text(editing ? 'Ada perubahan yang belum disimpan.' : 'Profil tersimpan di perangkat ini.', style: AppText.caption()),
                    ],
                  ),
                ),
                InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.red.withOpacity(.10),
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
                    decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
                    child: const Icon(Icons.add_rounded, color: AppColors.muted, size: 18),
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
                  const Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 18),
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
  const _PreferenceTile({required this.icon, required this.title, required this.subtitle, required this.trailing});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: f1Card(),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: AppColors.surface2, borderRadius: BorderRadius.circular(10)),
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
      );
}

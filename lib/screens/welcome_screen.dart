import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/theme.dart';
import '../core/teams.dart';
import '../widgets/f1_widgets.dart';
import 'main_shell.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final name = TextEditingController();
  String? selected;

  Future<void> save() async {
    if (name.text.trim().isEmpty || selected == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', name.text.trim());
    await prefs.setString('team', selected!);
    await prefs.setBool('profile_ready', true);
    if (mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainShell()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = name.text.trim().isNotEmpty && selected != null;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Brand(),
              const SizedBox(height: 4),
              Text('Buat Profilmu', style: AppText.titleLarge()),
              const SizedBox(height: 4),
              Text('Perkenalkan dirimu dan pilih tim F1 favoritmu.', style: AppText.body(AppColors.muted)),
              const SizedBox(height: 20),
              Text('Namamu', style: AppText.label()),
              const SizedBox(height: 8),
              TextField(
                controller: name,
                onChanged: (_) => setState(() {}),
                style: AppText.body(),
                decoration: const InputDecoration(hintText: 'Masukkan namamu…'),
              ),
              const SizedBox(height: 20),
              Text('Tim Favoritmu', style: AppText.label()),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  itemCount: f1TeamChoices.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.48,
                  ),
                  itemBuilder: (_, i) {
                    final team = f1TeamChoices[i];
                    final active = selected == team.name;
                    return InkWell(
                      onTap: () => setState(() => selected = team.name),
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        decoration: f1Card(
                          radius: 14,
                          color: active ? AppColors.red.withValues(alpha: .12) : AppColors.surface,
                        ).copyWith(
                          border: Border.all(
                            color: active ? AppColors.red : AppColors.border,
                            width: active ? 1.4 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              team.mark,
                              style: AppText.label(active ? AppColors.text : AppColors.text).copyWith(
                                fontWeight: FontWeight.w900,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              team.name,
                              style: AppText.caption(active ? AppColors.text : AppColors.muted),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              PrimaryButton(text: 'Lanjutkan', onTap: ready ? save : null),
            ],
          ),
        ),
      ),
    );
  }
}

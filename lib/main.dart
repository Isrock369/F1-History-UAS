import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_settings.dart';
import 'core/theme.dart';
import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/location_service.dart';
import 'services/reminder_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: AppColors.bg,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  await AppSettings.load();
  await locationService.initTimezone();
  await reminders.init();
  runApp(const F1HistoryApp());
}

class F1HistoryApp extends StatelessWidget {
  const F1HistoryApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'F1 HISTORY',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Bootstrap(),
      );
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});

  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  bool _navigating = false;

  Future<void> _finishSplash() async {
    if (_navigating) return;
    _navigating = true;

    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;

    final target = prefs.getBool('profile_ready') == true
        ? const MainShell()
        : const WelcomeScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: target,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SplashScreen(
      onFinished: _finishSplash,
    );
  }
}

import 'package:flutter/material.dart';

import '../core/navigation.dart';
import '../widgets/f1_widgets.dart';
import 'grand_prix_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'schedule_screen.dart';
import 'standings_screen.dart';

/// Main navigation is intentionally lazy.
///
/// Each tab is created only when the user opens it to avoid firing a burst of
/// OpenF1 requests at startup.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final List<Widget?> _pages = List<Widget?>.filled(ShellTab.count, null);

  @override
  void initState() {
    super.initState();
    _ensurePage(ShellNav.index.value);
    ShellNav.index.addListener(_onTabChanged);
  }

  Widget _buildPage(int index) {
    return switch (index) {
      ShellTab.home => const HomeScreen(),
      ShellTab.grandPrix => const GrandPrixScreen(),
      ShellTab.schedule => const ScheduleScreen(),
      ShellTab.standings => const StandingsScreen(),
      ShellTab.profile => const ProfileScreen(),
      _ => const HomeScreen(),
    };
  }

  void _ensurePage(int index) {
    if (index >= 0 && index < _pages.length) {
      _pages[index] ??= _buildPage(index);
    }
  }

  void _onTabChanged() {
    if (!mounted) return;
    final index = ShellNav.index.value;
    setState(() => _ensurePage(index));
  }

  @override
  void dispose() {
    ShellNav.index.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = ShellNav.index.value;
    return Scaffold(
      body: IndexedStack(
        index: index,
        children: List.generate(
          ShellTab.count,
          (i) => _pages[i] ?? const SizedBox.shrink(),
        ),
      ),
      bottomNavigationBar: AppBottomNav(active: index),
    );
  }
}

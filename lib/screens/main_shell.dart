import 'package:flutter/material.dart';
import '../core/navigation.dart';
import '../widgets/f1_widgets.dart';
import 'home_screen.dart';
import 'grand_prix_screen.dart';
import 'standings_screen.dart';
import 'profile_screen.dart';

/// Main navigation is intentionally lazy.
///
/// The previous implementation instantiated all four tabs at startup via an
/// IndexedStack. Home, Grand Prix, and Standings each immediately called
/// OpenF1, producing a burst of HTTP requests and triggering HTTP 429 on the
/// public historical API. Here a tab is created only when the user opens it.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final List<Widget?> _pages = List<Widget?>.filled(4, null);

  @override
  void initState() {
    super.initState();
    _ensurePage(ShellNav.index.value);
    ShellNav.index.addListener(_onTabChanged);
  }

  Widget _buildPage(int index) {
    return switch (index) {
      0 => const HomeScreen(),
      1 => const GrandPrixScreen(),
      2 => const StandingsScreen(),
      3 => const ProfileScreen(),
      _ => const HomeScreen(),
    };
  }

  void _ensurePage(int index) {
    _pages[index] ??= _buildPage(index);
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
          4,
          (i) => _pages[i] ?? const SizedBox.shrink(),
        ),
      ),
      bottomNavigationBar: AppBottomNav(active: index),
    );
  }
}

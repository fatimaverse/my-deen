import 'package:flutter/material.dart';

import '../services/prayer_controller.dart';

import 'home_screen.dart';
import 'prayer_screen.dart';
import '../widgets/glass_nav_bar.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int selectedIndex = 0;

  final prayerController = PrayerController();

  @override
  void dispose() {
    prayerController.dispose();
    super.dispose();
  }

  late final List<Widget> screens = [
    HomeScreen(controller: prayerController),
    PrayerScreen(controller: prayerController),
    const _PlaceholderScreen(title: 'Quran', icon: Icons.menu_book_rounded),
    const _PlaceholderScreen(title: 'Duas', icon: Icons.favorite_rounded),
    const _PlaceholderScreen(title: 'More', icon: Icons.more_horiz_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,

      body: IndexedStack(index: selectedIndex, children: screens),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        child: GlassNavBar(
          selectedIndex: selectedIndex,
          onItemSelected: (index) {
            setState(() {
              selectedIndex = index;
            });
          },
        ),
      ),
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const _PlaceholderScreen({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,

      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 50),

            const SizedBox(height: 15),

            Text(
              title,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 6),

            const Text('Coming next', style: TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../services/app_preferences.dart';
import '../services/prayer_controller.dart';
import '../services/prayer_reminders.dart';

import '../widgets/glass_nav_bar.dart';
import 'duas_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'prayer_screen.dart';
import 'quran_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.preferences});

  final AppPreferences preferences;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selectedIndex = 0;

  final prayerController = PrayerController();
  late final reminders = PrayerReminders(prayerController);

  @override
  void dispose() {
    reminders.dispose();
    prayerController.dispose();
    super.dispose();
  }

  late final List<Widget> screens = [
    HomeScreen(
      controller: prayerController,
      preferences: widget.preferences,
      onOpenQuran: () => setState(() => selectedIndex = 2),
      onOpenPrayers: () => setState(() => selectedIndex = 1),
      onOpenSettings: () => setState(() => selectedIndex = 4),
    ),
    PrayerScreen(controller: prayerController),

    const QuranScreen(),

    const DuasScreen(),

    MoreScreen(
      preferences: widget.preferences,
      prayers: prayerController,
      reminders: reminders,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,

      extendBody: true,

      body: IndexedStack(index: selectedIndex, children: screens),

      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),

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

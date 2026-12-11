import 'package:flutter/material.dart';

import 'screens/main_shell.dart';
import 'services/app_preferences.dart';

void main() {
  runApp(const MyDeenApp());
}

class MyDeenApp extends StatefulWidget {
  const MyDeenApp({super.key});

  @override
  State<MyDeenApp> createState() => _MyDeenAppState();
}

class _MyDeenAppState extends State<MyDeenApp> {
  final _preferences = AppPreferences();

  @override
  void initState() {
    super.initState();
    _preferences.load();
  }

  @override
  void dispose() {
    _preferences.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: _preferences, builder: _buildApp);
  }

  Widget _buildApp(BuildContext context, Widget? child) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'My Deen',

      // ─────────────────────────────────────
      // LIGHT THEME
      // ─────────────────────────────────────
      theme: ThemeData(
        brightness: Brightness.light,
        useMaterial3: true,

        scaffoldBackgroundColor: const Color(0xFFF4F1EC),

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9B8065),
          brightness: Brightness.light,
          primary: const Color(0xFF8C725A),
          secondary: const Color(0xFFB49A82),
          tertiary: const Color(0xFF9A879E),
          surface: const Color(0xFFF8F6F2),
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),

        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFF292622)),
          bodyMedium: TextStyle(color: Color(0xFF45413D)),
          titleLarge: TextStyle(color: Color(0xFF24211E)),
        ),
      ),

      // ─────────────────────────────────────
      // DARK THEME
      // ─────────────────────────────────────
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        useMaterial3: true,

        scaffoldBackgroundColor: const Color(0xFF121110),

        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFC5A98C),
          brightness: Brightness.dark,
          primary: const Color(0xFFC5A98C),
          secondary: const Color(0xFFA99282),
          tertiary: const Color(0xFFA897AA),
          surface: const Color(0xFF1A1816),
        ),

        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),

        textTheme: const TextTheme(
          bodyLarge: TextStyle(color: Color(0xFFF3EFE9)),
          bodyMedium: TextStyle(color: Color(0xFFD0CBC4)),
          titleLarge: TextStyle(color: Color(0xFFF5F1EB)),
        ),
      ),

      themeMode: _preferences.theme,

      home: MainShell(preferences: _preferences),
    );
  }
}

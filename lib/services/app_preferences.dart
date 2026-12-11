import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences extends ChangeNotifier {
  static const _themeKey = 'app_theme_mode';
  static const _hijriKey = 'hijri_day_adjustment';

  ThemeMode theme = ThemeMode.system;
  int hijriAdjustment = 0;
  bool _disposed = false;
  SharedPreferences? _store;

  bool get ready => _store != null;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      _store = prefs;
      theme = ThemeMode.values.firstWhere(
        (mode) => mode.name == prefs.get(_themeKey),
        orElse: () => ThemeMode.system,
      );
      final saved = prefs.get(_hijriKey);
      hijriAdjustment = saved is int ? saved.clamp(-2, 2) : 0;
      notifyListeners();
    } catch (error, stackTrace) {
      debugPrint('App preferences unavailable: $error');
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }
  }

  Future<void> setTheme(ThemeMode value) async {
    if (await _store?.setString(_themeKey, value.name) != true) {
      throw StateError('Theme preference could not be saved.');
    }
    if (_disposed) return;
    theme = value;
    notifyListeners();
  }

  Future<void> setHijriAdjustment(int value) async {
    if (await _store?.setInt(_hijriKey, value) != true) {
      throw StateError('Hijri adjustment could not be saved.');
    }
    if (_disposed) return;
    hijriAdjustment = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

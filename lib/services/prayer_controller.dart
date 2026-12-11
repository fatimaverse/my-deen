import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prayer_model.dart';
import 'device_prayer_location.dart';
import 'prayer_service.dart';
import 'prayer_tracker.dart';

class PrayerController extends ChangeNotifier with WidgetsBindingObserver {
  PrayerController({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now {
    WidgetsBinding.instance.addObserver(this);
    _refresh(force: true);
    _startTimer();
    unawaited(_load());
  }

  static const settingsKey = 'prayer_settings_v1';

  final DateTime Function() _clock;
  final countdown = ValueNotifier<PrayerCountdown>((
    next: null,
    remaining: null,
    progress: 0,
  ));
  late final clockTime = ValueNotifier<DateTime>(_clock());
  Timer? _timer;
  SharedPreferences? _preferences;
  PrayerTracker? _tracker;
  bool _disposed = false;
  bool _savingSettings = false;
  bool _locating = false;
  bool _savingCompletion = false;
  PrayerSettings settings = const PrayerSettings();
  late DateTime day;
  late Duration _offset;
  late String _zoneName;
  List<ScheduledPrayer> today = const [];
  List<ScheduledPrayer> _surrounding = const [];
  Set<Prayer> completed = const {};
  String? error;

  bool get ready => _preferences != null;
  bool canToggle(Prayer prayer) =>
      ready && prayer.isObligatory && !_savingCompletion;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      _preferences = prefs;
      _tracker = PrayerTracker(prefs);
      settings = PrayerSettings.decode(prefs.get(settingsKey));
      _refresh(force: true);
      unawaited(_loadLocationIfNeeded());
    } catch (exception, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: exception, stack: stackTrace),
      );
      if (_disposed) return;
      error = 'Prayer preferences could not be loaded.';
      notifyListeners();
    }
  }

  void _startTimer() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) => _refresh());
  }

  void _refresh({bool force = false}) {
    final now = _clock();
    clockTime.value = now;
    final local = settings.location?.localTime(now) ?? now.toLocal();
    final date = PrayerService.dateOnly(local);
    final changed =
        force ||
        date != day ||
        local.timeZoneOffset != _offset ||
        local.timeZoneName != _zoneName;
    if (changed) {
      day = date;
      _offset = local.timeZoneOffset;
      _zoneName = local.timeZoneName;
      today = PrayerService.schedule(settings, day);
      _surrounding = [
        ...PrayerService.schedule(
          settings,
          day.subtract(const Duration(days: 1)),
        ),
        ...today,
        ...PrayerService.schedule(settings, day.add(const Duration(days: 1))),
      ];
      completed = _tracker?.completed(day) ?? const {};
    }
    final previousNext = countdown.value.next;
    countdown.value = PrayerService.countdown(_surrounding, now);
    if (changed || previousNext != countdown.value.next) notifyListeners();
  }

  Future<void> _updateDeviceLocation() async {
    final previous = settings;
    if (previous.location?.usesDevice != true || _locating || _disposed) return;
    _locating = true;
    try {
      final location = await detectPrayerLocation(requestPermission: false);
      if (_disposed || !identical(previous, settings) || _savingSettings) {
        return;
      }
      if ((previous.location!.latitude - location.latitude).abs() < 0.005 &&
          (previous.location!.longitude - location.longitude).abs() < 0.005) {
        return;
      }
      await saveSettings(
        PrayerSettings(
          location: location,
          method: previous.method,
          hanafi: previous.hanafi,
          adjustments: previous.adjustments,
        ),
      );
    } on PrayerLocationException {
      // Retain the last coordinates when foreground location is unavailable.
    } catch (error) {
      debugPrint('Could not update prayer location: ${error.runtimeType}');
    } finally {
      _locating = false;
    }
  }

  Future<void> _loadLocationIfNeeded() async {
    if (settings.location != null || _locating || _disposed) return;
    _locating = true;
    try {
      final location = await detectPrayerLocation();
      if (_disposed || _savingSettings) return;
      await saveSettings(PrayerSettings(location: location));
    } on PrayerLocationException catch (exception) {
      if (_disposed) return;
      error = exception.message;
      notifyListeners();
    } catch (exception, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(exception: exception, stack: stackTrace),
      );
      if (_disposed) return;
      error = 'Location is unavailable. Select a city in Prayer settings.';
      notifyListeners();
    } finally {
      _locating = false;
    }
  }

  Future<void> saveSettings(PrayerSettings value) async {
    final prefs = _preferences;
    if (prefs == null || _savingSettings) {
      throw StateError('Prayer settings are not ready to save.');
    }
    _savingSettings = true;
    try {
      if (!await prefs.setString(settingsKey, value.encode())) {
        await prefs.reload();
        throw StateError('Prayer settings could not be saved.');
      }
      if (_disposed) return;
      settings = value;
      _refresh(force: true);
    } finally {
      _savingSettings = false;
    }
  }

  Future<void> toggle(Prayer prayer) async {
    if (!canToggle(prayer)) return;
    final date = day;
    final value = !completed.contains(prayer);
    _savingCompletion = true;
    notifyListeners();
    try {
      await _tracker!.setCompleted(date, prayer, value);
    } finally {
      _savingCompletion = false;
      if (!_disposed) {
        completed = _tracker!.completed(day);
        notifyListeners();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh(force: true);
      _startTimer();
      unawaited(_updateDeviceLocation());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    countdown.dispose();
    clockTime.dispose();
    super.dispose();
  }
}

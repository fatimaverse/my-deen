import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/prayer_model.dart';
import 'prayer_controller.dart';
import 'prayer_service.dart';

typedef PrayerReminder = ({int id, Prayer prayer, DateTime time});

List<PrayerReminder> planPrayerReminders(
  PrayerSettings settings,
  Set<Prayer> enabled,
  DateTime now,
) {
  final location = settings.location;
  if (location == null || enabled.isEmpty) return const [];
  final firstDay = PrayerService.dateOnly(location.localTime(now));
  return [
    for (var offset = 0; offset < 7; offset++)
      for (final entry in PrayerService.schedule(
        settings,
        firstDay.add(Duration(days: offset)),
      ))
        if (entry.prayer.isObligatory &&
            enabled.contains(entry.prayer) &&
            entry.time.isAfter(now))
          (
            id:
                entry.day.millisecondsSinceEpoch ~/
                    Duration.millisecondsPerDay *
                    8 +
                entry.prayer.index,
            prayer: entry.prayer,
            time: entry.time,
          ),
  ]..sort((a, b) => a.time.compareTo(b.time));
}

class PrayerReminders extends ChangeNotifier {
  PrayerReminders(this.prayers) {
    if (!supported) return;
    prayers.addListener(_queueSync);
    unawaited(_load());
  }

  static const _key = 'prayer_reminders_v1';
  static const _channel = MethodChannel('my_deen/prayer_reminders');

  final PrayerController prayers;
  final bool supported =
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  SharedPreferences? _preferences;
  Set<Prayer> enabled = const {};
  bool saving = false;
  String? error;
  String? _applied;
  bool _dirty = false;
  bool _syncing = false;
  bool _disposed = false;

  bool get ready => _preferences != null && prayers.ready;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      _preferences = prefs;
      final saved = prefs.get(_key);
      enabled = {
        if (saved is List)
          for (final prayer in Prayer.values)
            if (prayer.isObligatory && saved.contains(prayer.name)) prayer,
      };
      notifyListeners();
      _queueSync();
    } catch (_) {
      _setError('Prayer reminder settings could not be loaded.');
    }
  }

  Future<void> setEnabled(Prayer prayer, bool value) async {
    final prefs = _preferences;
    if (prefs == null || !ready || saving || !prayer.isObligatory) return;
    saving = true;
    notifyListeners();
    try {
      if (value &&
          await _channel.invokeMethod<bool>('requestPermission') != true) {
        _setError('Allow notifications for My Deen in Android settings.');
        return;
      }
      final next = {...enabled};
      if (value) {
        next.add(prayer);
      } else {
        next.remove(prayer);
      }
      if (!await prefs.setStringList(
        _key,
        next.map((item) => item.name).toList(),
      )) {
        throw StateError('Reminder preferences could not be saved.');
      }
      if (_disposed) return;
      enabled = next;
      _applied = null;
      _queueSync();
    } catch (_) {
      _setError('Could not save prayer reminder settings.');
    } finally {
      if (!_disposed) {
        saving = false;
        notifyListeners();
      }
    }
  }

  void _setError(String? message) {
    if (_disposed || error == message) return;
    error = message;
    notifyListeners();
  }

  void _queueSync() {
    if (!ready || _disposed) return;
    _dirty = true;
    if (!_syncing) unawaited(_sync());
  }

  Future<void> _sync() async {
    _syncing = true;
    try {
      while (_dirty && !_disposed) {
        _dirty = false;
        try {
          final now = prayers.clockTime.value;
          final settings = prayers.settings;
          final zone = settings.location?.localTime(now);
          final allowed =
              enabled.isEmpty ||
              await _channel.invokeMethod<bool>('notificationsEnabled') == true;
          if (_disposed) return;
          final signature = [
            prayers.day,
            zone?.timeZoneName,
            zone?.timeZoneOffset,
            settings.encode(),
            ...Prayer.values.where(enabled.contains),
            allowed,
          ].join('|');
          if (signature == _applied) continue;
          final plan = allowed
              ? planPrayerReminders(settings, enabled, now)
              : <PrayerReminder>[];
          await _channel.invokeMethod<void>('replaceSchedule', [
            for (final item in plan)
              {
                'id': item.id,
                'label': item.prayer.label,
                'when': item.time.millisecondsSinceEpoch,
              },
          ]);
          if (_disposed) return;
          _applied = signature;
          _setError(
            !allowed
                ? 'Allow notifications for My Deen in Android settings.'
                : enabled.isNotEmpty && zone == null
                ? 'Set a prayer location to schedule reminders.'
                : null,
          );
        } catch (_) {
          _applied = null;
          _setError(
            'Could not schedule prayer reminders. Reopen the app to retry.',
          );
        }
      }
    } finally {
      _syncing = false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (supported) prayers.removeListener(_queueSync);
    super.dispose();
  }
}

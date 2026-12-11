import 'package:shared_preferences/shared_preferences.dart';

import '../models/prayer_model.dart';

class PrayerTracker {
  const PrayerTracker(this.preferences);

  final SharedPreferences preferences;

  String _key(DateTime day, Prayer prayer) =>
      'prayer_completed_${day.year}-${day.month}-${day.day}_${prayer.label}';

  Set<Prayer> completed(DateTime day) => {
    for (final prayer in Prayer.values)
      if (prayer.isObligatory && preferences.get(_key(day, prayer)) == true)
        prayer,
  };

  Future<void> setCompleted(DateTime day, Prayer prayer, bool completed) async {
    final key = _key(day, prayer);
    try {
      if (await preferences.setBool(key, completed)) return;
    } catch (_) {
      await preferences.reload();
      rethrow;
    }
    // SharedPreferences caches writes before the platform confirms them.
    await preferences.reload();
    throw StateError('Prayer completion could not be saved.');
  }
}

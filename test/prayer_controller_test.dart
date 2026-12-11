import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_deen/models/prayer_model.dart';
import 'package:my_deen/services/prayer_controller.dart';
import 'package:my_deen/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'legacy completion survives and resets at the selected location midnight',
    (tester) async {
      final settings = PrayerSettings(location: PrayerLocation.cities.first);
      SharedPreferences.setMockInitialValues({
        PrayerController.settingsKey: settings.encode(),
        'prayer_completed_2026-11-7_Fajr': true,
        'prayer_completed_2026-11-7_Isha': 'invalid saved data',
      });
      var now = DateTime.utc(2026, 11, 7, 18, 59, 59);
      final controller = PrayerController(clock: () => now);
      addTearDown(controller.dispose);
      await tester.pump();

      expect(controller.completed, {Prayer.fajr});
      await controller.toggle(Prayer.isha);
      expect(controller.completed, {Prayer.fajr, Prayer.isha});
      expect(controller.countdown.value.next?.day, DateTime.utc(2026, 11, 8));

      now = DateTime.utc(2026, 11, 7, 19);
      await tester.pump(const Duration(seconds: 1));
      expect(controller.day, DateTime.utc(2026, 11, 8));
      expect(controller.completed, isEmpty);
      expect(controller.countdown.value.next?.prayer, Prayer.fajr);
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('prayer_completed_2026-11-7_Fajr'), isTrue);
      expect(preferences.getBool('prayer_completed_2026-11-7_Isha'), isTrue);

      controller.didChangeAppLifecycleState(AppLifecycleState.paused);
    },
  );
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_deen/models/prayer_model.dart';
import 'package:my_deen/services/prayer_controller.dart';
import 'package:my_deen/services/prayer_reminders.dart';
import 'package:my_deen/services/prayer_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'seven-day reminder plan is future-only with stable unique IDs and DST',
    () {
      final settings = PrayerSettings(location: PrayerLocation.cities.last);
      final now = DateTime.utc(2026, 3, 7, 22);
      final plan = planPrayerReminders(settings, {
        Prayer.fajr,
        Prayer.isha,
        Prayer.sunrise,
      }, now);
      expect(plan.length, 13);
      expect(plan.map((entry) => entry.id).toSet(), hasLength(plan.length));
      expect(plan.every((entry) => entry.time.isAfter(now)), isTrue);
      expect(plan.first.prayer, Prayer.isha);
      expect(plan.first.time.timeZoneOffset, const Duration(hours: -5));
      expect(plan[1].prayer, Prayer.fajr);
      expect(plan[1].time.timeZoneOffset, const Duration(hours: -4));
      expect(
        plan.map((entry) => entry.id),
        planPrayerReminders(settings, {
          Prayer.isha,
          Prayer.fajr,
        }, now.add(const Duration(minutes: 1))).map((entry) => entry.id),
      );
      expect(
        planPrayerReminders(const PrayerSettings(), {Prayer.fajr}, now),
        isEmpty,
      );
    },
  );

  testWidgets(
    'denied Android notification permission does not enable a reminder',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      const channel = MethodChannel('my_deen/prayer_reminders');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'requestPermission') return false;
        if (call.method == 'replaceSchedule') return null;
        throw PlatformException(code: 'unexpected');
      });
      SharedPreferences.setMockInitialValues({});
      final prayers = PrayerController();
      final reminders = PrayerReminders(prayers);
      try {
        await tester.pump();
        await reminders.setEnabled(Prayer.fajr, true);
        expect(reminders.enabled, isEmpty);
        expect(reminders.error, contains('Android settings'));
        expect(
          (await SharedPreferences.getInstance()).get('prayer_reminders_v1'),
          isNull,
        );
      } finally {
        reminders.dispose();
        prayers.dispose();
        messenger.setMockMethodCallHandler(channel, null);
        debugDefaultTargetPlatformOverride = null;
      }
    },
  );

  testWidgets('Windows exposes a supported fallback without Android calls', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    SharedPreferences.setMockInitialValues({});
    final prayers = PrayerController();
    final reminders = PrayerReminders(prayers);
    try {
      await tester.pump();
      expect(reminders.supported, isFalse);
      expect(reminders.ready, isFalse);
    } finally {
      reminders.dispose();
      prayers.dispose();
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

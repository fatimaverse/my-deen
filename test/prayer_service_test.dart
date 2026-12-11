import 'package:flutter_test/flutter_test.dart';
import 'package:my_deen/models/prayer_model.dart';
import 'package:my_deen/services/prayer_service.dart';

void main() {
  final karachi = PrayerLocation.cities[1];
  final day = DateTime.utc(2026, 11, 7);

  test('Karachi Hanafi times agree with the independent AlAdhan reference', () {
    // AlAdhan timings/07-11-2026, 24.86 N, 67.01 E, method 1, school 1.
    // Allow two minutes for preset offsets and astronomical rounding.
    final result = PrayerService.schedule(
      PrayerSettings(
        location: karachi,
        method: PrayerMethod.karachi,
        hanafi: true,
      ),
      day,
    );
    const expectedMinutes = [325, 403, 736, 973, 1068, 1146];
    expect(result.map((entry) => entry.prayer), Prayer.values);
    for (var i = 0; i < result.length; i++) {
      final time = result[i].time;
      final actualMinutes = time.hour * 60 + time.minute;
      expect(time.timeZoneOffset, const Duration(hours: 5));
      expect(
        actualMinutes,
        closeTo(expectedMinutes[i], 2),
        reason: result[i].prayer.label,
      );
    }
  });

  test(
    'Asr calculation and individual adjustments can be selected independently',
    () {
      final standard = PrayerService.schedule(
        PrayerSettings(location: karachi, method: PrayerMethod.karachi),
        day,
      );
      final hanafi = PrayerService.schedule(
        PrayerSettings(
          location: karachi,
          method: PrayerMethod.karachi,
          hanafi: true,
          adjustments: const {Prayer.fajr: 7},
        ),
        day,
      );
      expect(
        hanafi.first.time.difference(standard.first.time),
        const Duration(minutes: 7),
      );
      expect(hanafi[3].time.isAfter(standard[3].time), isTrue);
      expect(hanafi[4].time, standard[4].time);
    },
  );

  test('countdown crosses Isha and a daylight-saving transition', () {
    final newYork = PrayerLocation.cities.last;
    final settings = PrayerSettings(location: newYork);
    final saturday = PrayerService.schedule(settings, DateTime.utc(2026, 3, 7));
    final sunday = PrayerService.schedule(settings, DateTime.utc(2026, 3, 8));
    final now = saturday.last.time.add(const Duration(minutes: 1));
    final countdown = PrayerService.countdown([...saturday, ...sunday], now);
    expect(saturday.last.time.timeZoneOffset, const Duration(hours: -5));
    expect(sunday.first.time.timeZoneOffset, const Duration(hours: -4));
    expect(countdown.next, sunday.first);
    expect(countdown.remaining, sunday.first.time.difference(now));
    expect(countdown.remaining!.isNegative, isFalse);
    expect(
      sunday.first.time.difference(saturday.first.time).inMinutes,
      isNot(1440),
    );
  });

  test(
    'sunrise is displayed as a solar event and skipped by the countdown',
    () {
      final times = PrayerService.schedule(
        PrayerSettings(location: karachi),
        day,
      );
      expect(
        PrayerService.countdown(times, times.first.time).next?.prayer,
        Prayer.dhuhr,
      );
    },
  );

  test('saved settings round trip and invalid data falls back safely', () {
    final saved = PrayerSettings(
      location: karachi,
      method: PrayerMethod.karachi,
      hanafi: true,
      adjustments: const {Prayer.isha: -4},
    );
    final restored = PrayerSettings.decode(saved.encode());
    expect(restored.location?.zone, 'Asia/Karachi');
    expect(restored.location?.longitude, karachi.longitude);
    expect(restored.method, PrayerMethod.karachi);
    expect(restored.hanafi, isTrue);
    expect(restored.adjustments, {Prayer.isha: -4});
    expect(PrayerSettings.decode('{bad').location, isNull);
    expect(PrayerLocation.validCoordinates(double.nan, 25), isFalse);
    expect(PrayerLocation.validZone('Fake/Zone'), isFalse);
    expect(PrayerService.schedule(const PrayerSettings(), day), isEmpty);
  });
}

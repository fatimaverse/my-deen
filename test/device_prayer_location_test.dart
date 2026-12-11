import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:my_deen/services/device_prayer_location.dart';

class _LocationPlatform extends GeolocatorPlatform {
  _LocationPlatform({required this.servicesEnabled, required this.permission});

  final bool servicesEnabled;
  final LocationPermission permission;
  int prompts = 0;

  @override
  Future<bool> isLocationServiceEnabled() async => servicesEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async {
    prompts++;
    return permission;
  }
}

void main() {
  final platform = GeolocatorPlatform.instance;
  tearDown(() => GeolocatorPlatform.instance = platform);

  test('denied permission offers a manual location', () async {
    final fake = _LocationPlatform(
      servicesEnabled: true,
      permission: LocationPermission.denied,
    );
    GeolocatorPlatform.instance = fake;
    await expectLater(
      detectPrayerLocation(),
      throwsA(
        isA<PrayerLocationException>().having(
          (error) => error.message,
          'message',
          contains('select a city'),
        ),
      ),
    );
    expect(fake.prompts, 1);
  });

  test(
    'disabled location services offer manual selection without prompting',
    () async {
      final fake = _LocationPlatform(
        servicesEnabled: false,
        permission: LocationPermission.denied,
      );
      GeolocatorPlatform.instance = fake;
      await expectLater(
        detectPrayerLocation(),
        throwsA(isA<PrayerLocationException>()),
      );
      expect(fake.prompts, 0);
    },
  );
}

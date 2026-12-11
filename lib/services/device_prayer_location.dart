import 'dart:async';

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import 'prayer_service.dart';

class PrayerLocationException implements Exception {
  const PrayerLocationException(this.message);

  final String message;
}

Future<PrayerLocation> detectPrayerLocation({
  bool requestPermission = true,
}) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const PrayerLocationException(
        'Turn on device location in system settings or select a city.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && requestPermission) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const PrayerLocationException(
        'Allow location access in system settings or select a city.',
      );
    }
    if (permission == LocationPermission.denied) {
      throw const PrayerLocationException(
        'Location access was denied. You can select a city instead.',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 12),
      ),
    );
    if (!PrayerLocation.validCoordinates(
      position.latitude,
      position.longitude,
    )) {
      throw const PrayerLocationException(
        'The device returned invalid coordinates.',
      );
    }
    return PrayerLocation(
      PrayerLocation.deviceLabel,
      position.latitude,
      position.longitude,
    );
  } on PermissionDeniedException {
    throw const PrayerLocationException(
      'Allow location access in system settings or select a city.',
    );
  } on LocationServiceDisabledException {
    throw const PrayerLocationException(
      'Turn on device location in system settings or select a city.',
    );
  } on TimeoutException {
    throw const PrayerLocationException(
      'Could not find your location. Try again or select a city.',
    );
  } on MissingPluginException {
    throw const PrayerLocationException(
      'Select a city to set the prayer location on this device.',
    );
  } on PlatformException {
    throw const PrayerLocationException(
      'Device location is unavailable. Select a city or try again.',
    );
  } on UnsupportedError {
    throw const PrayerLocationException(
      'Select a city to set the prayer location on this device.',
    );
  }
}

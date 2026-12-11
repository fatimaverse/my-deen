import 'dart:convert';

import 'package:adhan_dart/adhan_dart.dart' as adhan;
import 'package:flutter/material.dart';
import 'package:timezone/data/latest_all.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

import '../models/prayer_model.dart';

enum PrayerMethod {
  worldLeague('Muslim World League'),
  karachi('University of Islamic Sciences, Karachi'),
  northAmerica('North America (ISNA)'),
  egyptian('Egyptian General Authority of Survey');

  const PrayerMethod(this.label);

  final String label;

  adhan.CalculationParameters get parameters => switch (this) {
    worldLeague => adhan.CalculationMethodParameters.muslimWorldLeague(),
    karachi => adhan.CalculationMethodParameters.karachi(),
    northAmerica => adhan.CalculationMethodParameters.northAmerica(),
    egyptian => adhan.CalculationMethodParameters.egyptian(),
  };
}

class PrayerLocation {
  const PrayerLocation(this.label, this.latitude, this.longitude, [this.zone]);

  final String label;
  final double latitude;
  final double longitude;
  final String? zone;

  static const deviceLabel = 'Device location';
  bool get usesDevice => label == deviceLabel && zone == null;

  static const cities = [
    PrayerLocation('Islamabad, Pakistan', 33.69, 73.06, 'Asia/Karachi'),
    PrayerLocation('Karachi, Pakistan', 24.86, 67.01, 'Asia/Karachi'),
    PrayerLocation('Lahore, Pakistan', 31.56, 74.35, 'Asia/Karachi'),
    PrayerLocation('London, United Kingdom', 51.51, -0.13, 'Europe/London'),
    PrayerLocation(
      'New York, United States',
      40.71,
      -74.01,
      'America/New_York',
    ),
  ];

  static final bool _zonesReady = _initializeZones();

  static bool _initializeZones() {
    zones.initializeTimeZones();
    return true;
  }

  static bool validZone(String? zone) =>
      zone == null ||
      (_zonesReady && tz.timeZoneDatabase.locations.containsKey(zone));

  static bool validCoordinates(double lat, double lng) =>
      lat.isFinite && lng.isFinite && lat.abs() < 90 && lng.abs() <= 180;

  DateTime localTime(DateTime instant) {
    final name = zone;
    if (name == null) return instant.toLocal();
    if (!validZone(name)) throw ArgumentError.value(name, 'zone');
    return tz.TZDateTime.from(instant, tz.getLocation(name));
  }

  Map<String, Object?> toJson() => {
    'label': label,
    'latitude': latitude,
    'longitude': longitude,
    'zone': zone,
  };

  static PrayerLocation? fromJson(Object? value) {
    if (value
        case {
          'label': final String label,
          'latitude': final num lat,
          'longitude': final num lng,
          'zone': final String? zone,
        }
        when validCoordinates(lat.toDouble(), lng.toDouble()) &&
            validZone(zone)) {
      return PrayerLocation(label, lat.toDouble(), lng.toDouble(), zone);
    }
    return null;
  }
}

class PrayerSettings {
  const PrayerSettings({
    this.location,
    this.method = PrayerMethod.worldLeague,
    this.hanafi = false,
    this.adjustments = const {},
  });

  final PrayerLocation? location;
  final PrayerMethod method;
  final bool hanafi;
  final Map<Prayer, int> adjustments;

  String encode() => jsonEncode({
    'location': location?.toJson(),
    'method': method.name,
    'hanafi': hanafi,
    'adjustments': {
      for (final entry in adjustments.entries) entry.key.name: entry.value,
    },
  });

  static PrayerSettings decode(Object? value) {
    if (value is! String) return const PrayerSettings();
    final Object? data;
    try {
      data = jsonDecode(value);
    } on FormatException {
      return const PrayerSettings();
    }
    if (data is! Map<String, dynamic>) return const PrayerSettings();
    final methodName = data['method'];
    final rawAdjustments = data['adjustments'];
    final adjustments = rawAdjustments is Map<String, dynamic>
        ? rawAdjustments
        : const <String, dynamic>{};
    return PrayerSettings(
      location: PrayerLocation.fromJson(data['location']),
      method: PrayerMethod.values.firstWhere(
        (method) => method.name == methodName,
        orElse: () => PrayerMethod.worldLeague,
      ),
      hanafi: data['hanafi'] == true,
      adjustments: {
        for (final prayer in Prayer.values)
          if (adjustments[prayer.name] case final int minutes
              when minutes.abs() <= 60)
            prayer: minutes,
      },
    );
  }
}

typedef ScheduledPrayer = ({Prayer prayer, DateTime time, DateTime day});
typedef PrayerCountdown = ({
  ScheduledPrayer? next,
  Duration? remaining,
  double progress,
});

class PrayerService {
  static DateTime dateOnly(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  static List<ScheduledPrayer> schedule(
    PrayerSettings settings,
    DateTime date,
  ) {
    final location = settings.location;
    if (location == null) return const [];
    final day = dateOnly(date);
    final coordinates = adhan.Coordinates(
      location.latitude,
      location.longitude,
    );
    final parameters = settings.method.parameters
      ..madhab = settings.hanafi ? adhan.Madhab.hanafi : adhan.Madhab.shafi
      ..highLatitudeRule = adhan.HighLatitudeRule.recommended(coordinates);
    final adhan.PrayerTimes times;
    try {
      times = adhan.PrayerTimes(
        coordinates: coordinates,
        date: day,
        calculationParameters: parameters,
      );
    } on UnsupportedError {
      // At polar latitudes the underlying solar event may not occur.
      return const [];
    }
    final values = [
      times.fajr,
      times.sunrise,
      times.dhuhr,
      times.asr,
      times.maghrib,
      times.isha,
    ];
    return [
      for (var i = 0; i < Prayer.values.length; i++)
        (
          prayer: Prayer.values[i],
          time: location.localTime(
            values[i].add(
              Duration(minutes: settings.adjustments[Prayer.values[i]] ?? 0),
            ),
          ),
          day: day,
        ),
    ];
  }

  static PrayerCountdown countdown(
    List<ScheduledPrayer> prayers,
    DateTime now,
  ) {
    ScheduledPrayer? next;
    ScheduledPrayer? previous;
    for (final entry in prayers) {
      if (!entry.prayer.isObligatory) continue;
      if (entry.time.isAfter(now)) {
        if (next == null || entry.time.isBefore(next.time)) next = entry;
      } else if (previous == null || entry.time.isAfter(previous.time)) {
        previous = entry;
      }
    }
    if (next == null) return (next: null, remaining: null, progress: 0);
    final remaining = next.time.difference(now);
    final total = previous == null
        ? 0
        : next.time.difference(previous.time).inMilliseconds;
    return (
      next: next,
      remaining: remaining,
      progress: total <= 0
          ? 0
          : (1 - remaining.inMilliseconds / total).clamp(0.0, 1.0),
    );
  }

  static String formatTime(DateTime? date) {
    if (date == null) return '—';
    final time = TimeOfDay.fromDateTime(date);
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  static String formatCountdown(Duration? duration) {
    if (duration == null) return '—';
    return [
      duration.inHours,
      duration.inMinutes.remainder(60),
      duration.inSeconds.remainder(60),
    ].map((part) => part.toString().padLeft(2, '0')).join(':');
  }
}

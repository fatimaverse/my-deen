import 'package:flutter/material.dart';

enum Prayer {
  fajr('Fajr', Icons.wb_twilight_rounded),
  sunrise('Sunrise', Icons.wb_sunny_outlined),
  dhuhr('Dhuhr', Icons.wb_sunny_rounded),
  asr('Asr', Icons.wb_sunny_outlined),
  maghrib('Maghrib', Icons.nightlight_round),
  isha('Isha', Icons.dark_mode_rounded);

  const Prayer(this.label, this.icon);

  final String label;
  final IconData icon;

  bool get isObligatory => this != sunrise;
}

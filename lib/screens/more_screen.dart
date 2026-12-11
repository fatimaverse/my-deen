import 'dart:math' as math;

import 'package:adhan_dart/adhan_dart.dart' as adhan;
import 'package:flutter/material.dart';

import '../services/app_preferences.dart';
import '../services/hijri_date.dart';
import '../services/prayer_controller.dart';
import '../services/prayer_reminders.dart';
import '../widgets/glass_background.dart';
import '../widgets/glass_card.dart';
import 'dhikr_screen.dart';
import 'prayer_settings_dialog.dart';
import 'prayer_reminders_dialog.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({
    super.key,
    required this.preferences,
    required this.prayers,
    required this.reminders,
  });

  final AppPreferences preferences;
  final PrayerController prayers;
  final PrayerReminders reminders;

  void _openQibla(BuildContext context) {
    final location = prayers.settings.location;
    if (location == null) {
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Qibla'),
          content: const Text(
            'Set a prayer location to calculate the bearing to the Kaaba.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    final bearing = adhan.Qibla.qibla(
      adhan.Coordinates(location.latitude, location.longitude),
    );
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Qibla'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('True north'),
            const SizedBox(height: 6),
            Transform.rotate(
              angle: bearing * math.pi / 180,
              child: Icon(
                Icons.navigation_rounded,
                size: 66,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            Text('${bearing.toStringAsFixed(1)}° clockwise from true north'),
            Text(location.label),
            const SizedBox(height: 12),
            const Text(
              'The diagram uses a fixed north reference. Use a true-north map or a calibrated compass to orient yourself.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _setTheme(BuildContext context, ThemeMode value) async {
    try {
      await preferences.setTheme(value);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not save theme.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 108),
          children: [
            Text('More', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 18),
            GlassCard(
              padding: const EdgeInsets.all(8),
              borderRadius: BorderRadius.circular(24),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.repeat_rounded),
                    title: const Text('Dhikr'),
                    subtitle: const Text('Counter and personal goal'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(builder: (_) => const DhikrScreen()),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.explore_outlined),
                    title: const Text('Qibla'),
                    subtitle: const Text('Bearing from true north'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openQibla(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: const Text('Islamic calendar'),
                    subtitle: const Text('Calculated Hijri date'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (_) => _HijriDialog(preferences: preferences),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GlassCard(
              padding: const EdgeInsets.all(8),
              borderRadius: BorderRadius.circular(24),
              child: Column(
                children: [
                  ListenableBuilder(
                    listenable: prayers,
                    builder: (context, _) => ListTile(
                      leading: const Icon(Icons.location_on_outlined),
                      title: const Text('Prayer settings'),
                      subtitle: const Text('Location, method and adjustments'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: prayers.ready
                          ? () => showDialog<void>(
                              context: context,
                              builder: (_) =>
                                  PrayerSettingsDialog(controller: prayers),
                            )
                          : null,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined),
                    title: const Text('Prayer reminders'),
                    subtitle: Text(
                      reminders.supported
                          ? 'Choose which prayers to be reminded of'
                          : 'Available on Android',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (_) =>
                          PrayerRemindersDialog(reminders: reminders),
                    ),
                  ),
                  ListenableBuilder(
                    listenable: preferences,
                    builder: (context, _) => ListTile(
                      leading: const Icon(Icons.palette_outlined),
                      title: const Text('Theme'),
                      trailing: DropdownButton<ThemeMode>(
                        value: preferences.theme,
                        onChanged: preferences.ready
                            ? (value) => _setTheme(context, value!)
                            : null,
                        items: const [
                          DropdownMenuItem(
                            value: ThemeMode.system,
                            child: Text('System'),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.light,
                            child: Text('Light'),
                          ),
                          DropdownMenuItem(
                            value: ThemeMode.dark,
                            child: Text('Dark'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HijriDialog extends StatefulWidget {
  const _HijriDialog({required this.preferences});

  final AppPreferences preferences;

  @override
  State<_HijriDialog> createState() => _HijriDialogState();
}

class _HijriDialogState extends State<_HijriDialog> {
  DateTime _date = DateTime.now();
  bool _saving = false;
  String? _error;

  Future<void> _chooseDate() async {
    final first = DateTime(1901);
    final last = DateTime(2075, 12, 31);
    final selected = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(first) || _date.isAfter(last) ? null : _date,
      firstDate: first,
      lastDate: last,
    );
    if (mounted && selected != null) setState(() => _date = selected);
  }

  Future<void> _adjust(int value) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.preferences.setHijriAdjustment(value);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save the adjustment.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final adjustment = widget.preferences.hijriAdjustment;
    return AlertDialog(
      title: const Text('Islamic calendar'),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(MaterialLocalizations.of(context).formatFullDate(_date)),
          const SizedBox(height: 6),
          Text(
            formatHijriDate(_date, adjustment: adjustment) ??
                'Date unavailable',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          const Text(
            'Calculated using Umm al-Qura. Local moon-sighting dates can differ.',
          ),
          TextButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: const Text('Choose Gregorian date'),
          ),
          DropdownButton<int>(
            value: adjustment,
            onChanged: widget.preferences.ready && !_saving
                ? (value) => _adjust(value!)
                : null,
            items: [
              for (var days = -2; days <= 2; days++)
                DropdownMenuItem(
                  value: days,
                  child: Text(
                    'Adjustment ${days > 0 ? '+' : ''}$days day${days.abs() == 1 ? '' : 's'}',
                  ),
                ),
            ],
          ),
          if (_error case final String error) Text(error),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

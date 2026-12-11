import 'package:flutter/material.dart';

import '../models/prayer_model.dart';
import '../services/prayer_reminders.dart';

class PrayerRemindersDialog extends StatelessWidget {
  const PrayerRemindersDialog({super.key, required this.reminders});

  final PrayerReminders reminders;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: reminders,
      builder: (context, _) => AlertDialog(
        title: const Text('Prayer reminders'),
        scrollable: true,
        content: SizedBox(
          width: 340,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!reminders.supported)
                const Text(
                  'Prayer reminders are available on Android. This device can still show the prayer schedule and live countdown.',
                )
              else ...[
                const Text(
                  'Android may delay delivery when it limits background activity. Reminders use your Android notification sound.',
                ),
                if (reminders.prayers.settings.location == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text('Set a prayer location to schedule reminders.'),
                  ),
                for (final prayer in Prayer.values.where(
                  (item) => item.isObligatory,
                ))
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(prayer.label),
                    value: reminders.enabled.contains(prayer),
                    onChanged: reminders.ready && !reminders.saving
                        ? (value) => reminders.setEnabled(prayer, value)
                        : null,
                  ),
                if (reminders.error case final String message)
                  Text(
                    message,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ],
          ),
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
}

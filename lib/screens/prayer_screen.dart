import 'package:flutter/material.dart';

import '../services/prayer_service.dart';
import '../models/prayer_model.dart';
import '../services/prayer_controller.dart';
import 'prayer_settings_dialog.dart';
import '../widgets/glass_background.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import '../widgets/prayer_tile.dart';

class PrayerScreen extends StatelessWidget {
  const PrayerScreen({super.key, required this.controller});

  final PrayerController controller;

  void _showSettings(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => PrayerSettingsDialog(controller: controller),
    );
  }

  Future<void> _toggle(BuildContext context, Prayer prayer) async {
    try {
      await controller.toggle(prayer);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save prayer completion.')),
      );
    }
  }

  String _formattedDate(DateTime now) {
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${weekdays[now.weekday - 1]}, '
        '${now.day} ${months[now.month - 1]}';
  }

  // ─────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: controller, builder: _build);
  }

  Widget _build(BuildContext context, Widget? child) {
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;

    final primary = theme.colorScheme.primary;

    final next = controller.countdown.value.next;
    final completedCount = controller.completed.length;
    final location = controller.settings.location;
    final times = {
      for (final entry in controller.today) entry.prayer: entry.time,
    };

    return Scaffold(
      backgroundColor: Colors.transparent,

      body: GlassBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),

            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // ─────────────────────────
                // HEADER
                // ─────────────────────────

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Text(
                            'PRAYER TIMES',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 2.1,
                              color: isDark ? Colors.white38 : Colors.black38,
                            ),
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'Today',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1.7,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            _formattedDate(controller.day),
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          ),

                          const SizedBox(height: 12),

                          LiveClock(
                            clock: controller.clockTime,
                            convert: location?.localTime,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: primary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Tooltip(
                      message: 'Prayer settings',
                      child: InkWell(
                        borderRadius: BorderRadius.circular(17),
                        onTap: controller.ready
                            ? () => _showSettings(context)
                            : null,
                        child: Container(
                          width: 48,
                          height: 48,

                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(17),

                            color: isDark
                                ? Colors.white.withValues(alpha: 0.07)
                                : Colors.white.withValues(alpha: 0.48),

                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.13)
                                  : Colors.white.withValues(alpha: 0.78),
                            ),
                          ),

                          child: Icon(
                            Icons.location_on_outlined,
                            size: 21,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                // ─────────────────────────
                // NEXT PRAYER
                // ─────────────────────────
                ValueListenableBuilder<PrayerCountdown>(
                  valueListenable: controller.countdown,
                  builder: (context, countdown, _) => _PrayerCountdownCard(
                    countdown: countdown,
                    hasLocation: location != null,
                  ),
                ),

                const SizedBox(height: 34),

                // ─────────────────────────
                // TODAY
                // ─────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    const Text(
                      'Today',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                      ),
                    ),

                    Text(
                      !controller.ready
                          ? 'Loading...'
                          : '$completedCount / 5 completed',
                      style: TextStyle(
                        fontSize: 12,
                        color: primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // ─────────────────────────
                // PRAYER LIST
                // ─────────────────────────
                for (final prayer in Prayer.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PrayerTile(
                      prayer: prayer,
                      time: times[prayer],
                      isNext:
                          next?.day == controller.day && next?.prayer == prayer,
                      completed: controller.completed.contains(prayer),
                      onToggle: controller.canToggle(prayer)
                          ? () => _toggle(context, prayer)
                          : null,
                    ),
                  ),

                const SizedBox(height: 22),

                // ─────────────────────────
                // LOCATION
                // ─────────────────────────
                InkWell(
                  borderRadius: BorderRadius.circular(25),
                  onTap: controller.ready ? () => _showSettings(context) : null,
                  child: GlassCard(
                    padding: const EdgeInsets.all(18),

                    borderRadius: BorderRadius.circular(25),

                    opacity: isDark ? 0.055 : 0.34,

                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,

                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),

                            color: primary.withValues(alpha: 0.10),
                          ),

                          child: Icon(
                            Icons.location_on_rounded,
                            size: 19,
                            color: primary,
                          ),
                        ),

                        const SizedBox(width: 13),

                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,

                            children: [
                              const Text(
                                'Prayer location',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),

                              const SizedBox(height: 3),

                              Text(
                                location == null
                                    ? 'Choose location and method'
                                    : '${location.label} · ${location.zone ?? 'Device time zone'}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.black38,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Icon(
                          Icons.chevron_right_rounded,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ],
                    ),
                  ),
                ),
                if (controller.error case final String error) Text(error),
                if (location != null && controller.today.isEmpty)
                  const Text(
                    'Prayer times are unavailable for this location today.',
                  ),
                const SizedBox(height: 68),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrayerCountdownCard extends StatelessWidget {
  const _PrayerCountdownCard({
    required this.countdown,
    required this.hasLocation,
  });

  final PrayerCountdown countdown;
  final bool hasLocation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;
    final next = countdown.next;
    return GlassCard(
      padding: const EdgeInsets.all(26),

      borderRadius: BorderRadius.circular(34),

      opacity: isDark ? 0.075 : 0.42,

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,

                decoration: BoxDecoration(
                  shape: BoxShape.circle,

                  color: primary.withValues(alpha: 0.12),
                ),

                child: Icon(
                  next?.prayer.icon ?? Icons.nightlight_round,
                  color: primary,
                  size: 20,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,

                  children: [
                    Text(
                      'NEXT PRAYER',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      next == null
                          ? (hasLocation
                                ? 'Check your prayer settings'
                                : 'Choose a prayer location')
                          : '${next.prayer.label} is approaching',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          Text(
            next?.prayer.label ?? 'Prayer times',
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.8,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            PrayerService.formatTime(next?.time),
            style: TextStyle(
              fontSize: 15,
              color: isDark ? Colors.white54 : Colors.black45,
            ),
          ),

          const SizedBox(height: 25),

          ClipRRect(
            borderRadius: BorderRadius.circular(20),

            child: LinearProgressIndicator(
              value: countdown.progress,

              minHeight: 5,

              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.07)
                  : Colors.black.withValues(alpha: 0.05),

              valueColor: AlwaysStoppedAnimation<Color>(primary),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,

            children: [
              Text(
                PrayerService.formatCountdown(countdown.remaining),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: primary,
                  letterSpacing: -0.5,
                ),
              ),

              const SizedBox(width: 8),

              Padding(
                padding: const EdgeInsets.only(bottom: 3),

                child: Text(
                  next == null ? '' : 'remaining',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

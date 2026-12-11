import 'dart:ui';

import 'package:flutter/material.dart';

import '../services/prayer_service.dart';
import 'interactive_glass_card.dart';

class PrayerCard extends StatelessWidget {
  const PrayerCard({super.key, required this.countdown});

  final PrayerCountdown countdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primary = theme.colorScheme.primary;

    final next = countdown.next;
    final prayerName = next?.prayer.label ?? 'Prayer times';
    final prayerTime = PrayerService.formatTime(next?.time);

    return InteractiveGlassCard(
      padding: EdgeInsets.zero,
      borderRadius: BorderRadius.circular(34),
      opacity: isDark ? 0.075 : 0.40,

      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),

        child: Stack(
          children: [
            // ─────────────────────────────
            // LARGE ATMOSPHERIC GLOW
            // ─────────────────────────────

            Positioned(
              top: -100,
              right: -80,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 55, sigmaY: 55),
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: primary.withValues(alpha: isDark ? 0.18 : 0.12),
                  ),
                ),
              ),
            ),

            // ─────────────────────────────
            // CONTENT
            // ─────────────────────────────
            Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // TOP ROW
                  Row(
                    children: [
                      // ICON
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,

                          color: primary.withValues(alpha: 0.12),

                          border: Border.all(
                            color: primary.withValues(alpha: 0.16),
                          ),

                          boxShadow: [
                            BoxShadow(
                              color: primary.withValues(alpha: 0.16),
                              blurRadius: 22,
                              spreadRadius: -4,
                            ),
                          ],
                        ),

                        child: Icon(
                          next?.prayer.icon ?? Icons.wb_twilight_rounded,
                          size: 22,
                          color: primary,
                        ),
                      ),

                      const SizedBox(width: 14),

                      // LABEL
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'NEXT PRAYER',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                                color: isDark ? Colors.white38 : Colors.black38,
                              ),
                            ),

                            const SizedBox(height: 4),

                            Text(
                              next == null
                                  ? 'See the Prayer tab'
                                  : '$prayerName is approaching',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white60 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // TIME
                      Text(
                        prayerTime,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // PRAYER NAME
                  Text(
                    prayerName,
                    style: const TextStyle(
                      fontSize: 43,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -2.2,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    'Take a moment. Breathe. Prepare.',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white54 : Colors.black45,
                    ),
                  ),

                  const SizedBox(height: 25),

                  // PROGRESS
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

                  const SizedBox(height: 17),

                  // COUNTDOWN
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        PrayerService.formatCountdown(countdown.remaining),
                        style: TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -1,
                          color: primary,
                        ),
                      ),

                      const SizedBox(width: 9),

                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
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
            ),

            // ─────────────────────────────
            // TOP GLASS REFLECTION
            // ─────────────────────────────
            Positioned(
              top: 0,
              left: 35,
              right: 35,
              child: IgnorePointer(
                child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withValues(alpha: isDark ? 0.20 : 0.55),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

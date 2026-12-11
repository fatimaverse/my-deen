import 'package:flutter/material.dart';

import '../services/app_preferences.dart';
import '../services/hijri_date.dart';
import '../services/prayer_service.dart';
import '../services/prayer_controller.dart';
import '../widgets/glass_background.dart';
import '../widgets/glass_card.dart';
import '../widgets/live_clock.dart';
import '../widgets/home_quran_card.dart';
import '../widgets/prayer_card.dart';
import '../widgets/progress_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    this.preferences,
    this.onOpenQuran,
    this.onOpenPrayers,
    this.onOpenSettings,
  });

  final PrayerController controller;
  final AppPreferences? preferences;
  final VoidCallback? onOpenQuran;
  final VoidCallback? onOpenPrayers;
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: controller, builder: _build);
  }

  Widget _build(BuildContext context, Widget? child) {
    final completed = controller.completed.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final primary = Theme.of(context).colorScheme.primary;

    final prayerProgress = (completed / 5).clamp(0.0, 1.0);

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,

      body: GlassBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),

            padding: const EdgeInsets.fromLTRB(20, 22, 20, 125),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,

              children: [
                // ─────────────────────────
                // HEADER
                // ─────────────────────────

                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,

                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,

                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: primary,

                                  boxShadow: [
                                    BoxShadow(
                                      color: primary.withValues(alpha: 0.35),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                              ),

                              const SizedBox(width: 8),

                              Text(
                                'A PEACEFUL MOMENT',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2.1,
                                  color: isDark
                                      ? Colors.white38
                                      : Colors.black38,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 8),

                          const Text(
                            'My Deen',
                            style: TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -2,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            'Make time for what matters.',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white54 : Colors.black45,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 16),

                    Tooltip(
                      message: 'App settings',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onOpenSettings,
                        child: Container(
                          width: 52,
                          height: 52,

                          decoration: BoxDecoration(
                            shape: BoxShape.circle,

                            color: isDark
                                ? Colors.white.withValues(alpha: 0.07)
                                : Colors.white.withValues(alpha: 0.48),

                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.13)
                                  : Colors.white.withValues(alpha: 0.78),
                              width: 1.1,
                            ),

                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: isDark ? 0.22 : 0.07,
                                ),
                                blurRadius: 22,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),

                          child: Icon(
                            Icons.person_outline_rounded,
                            size: 23,
                            color: isDark ? Colors.white70 : Colors.black54,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // ─────────────────────────
                // LIVE TIME
                // ─────────────────────────
                GlassCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),

                  borderRadius: BorderRadius.circular(22),

                  opacity: isDark ? 0.045 : 0.30,

                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,

                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: primary.withValues(alpha: 0.09),
                        ),

                        child: Icon(
                          Icons.schedule_rounded,
                          size: 17,
                          color: primary,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text(
                              'CURRENT TIME',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.6,
                                color: isDark ? Colors.white38 : Colors.black38,
                              ),
                            ),

                            const SizedBox(height: 2),

                            LiveClock(
                              clock: controller.clockTime,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            ValueListenableBuilder<DateTime>(
                              valueListenable: controller.clockTime,
                              builder: (context, instant, _) {
                                final date = instant.toLocal();
                                final hijri = formatHijriDate(
                                  date,
                                  adjustment: preferences?.hijriAdjustment ?? 0,
                                );
                                return Text(
                                  [
                                    MaterialLocalizations.of(context)
                                        .formatMediumDate(date),
                                    ?hijri,
                                  ].join(" · "),
                                  style: Theme.of(context).textTheme.bodySmall,
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ─────────────────────────
                // HERO PRAYER
                // ─────────────────────────
                ValueListenableBuilder<PrayerCountdown>(
                  valueListenable: controller.countdown,
                  builder: (context, countdown, _) =>
                      PrayerCard(countdown: countdown),
                ),

                const SizedBox(height: 32),

                // ─────────────────────────
                // JOURNEY
                // ─────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,

                  children: [
                    const Text(
                      'Your journey',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                      ),
                    ),

                    Text(
                      '$completed / 5',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: primary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                SizedBox(
                  height: 160,

                  child: Row(
                    children: [
                      Expanded(
                        child: ProgressCard(
                          icon: Icons.mosque_rounded,
                          title: 'Prayer',
                          onTap: onOpenPrayers,
                          value: '$completed / 5',
                          subtitle: 'today',
                          progress: prayerProgress,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(child: HomeQuranCard(onOpenQuran: onOpenQuran)),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // ─────────────────────────
                // DAILY MOMENT
                // ─────────────────────────
                const Text(
                  'A moment for you',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 14),

                GlassCard(
                  padding: const EdgeInsets.all(26),

                  borderRadius: BorderRadius.circular(30),

                  opacity: isDark ? 0.065 : 0.40,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,

                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: primary.withValues(alpha: 0.10),
                            ),

                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 18,
                              color: primary,
                            ),
                          ),

                          const SizedBox(width: 10),

                          Text(
                            'QURAN REFLECTION',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.7,
                              color: isDark ? Colors.white38 : Colors.black38,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      Text(
                        'بِسْمِ اللَّهِ',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w500,
                          color: primary,
                        ),
                      ),

                      const SizedBox(height: 16),

                      Text(
                        '“Indeed, with hardship comes ease.”',
                        style: TextStyle(
                          fontSize: 18,
                          height: 1.5,
                          fontWeight: FontWeight.w400,
                          color: isDark
                              ? Colors.white70
                              : Colors.black.withValues(alpha: 0.65),
                        ),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        'Quran 94:6',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ─────────────────────────
                // ENCOURAGEMENT
                // ─────────────────────────
                GlassCard(
                  padding: const EdgeInsets.all(20),

                  borderRadius: BorderRadius.circular(26),

                  opacity: isDark ? 0.055 : 0.34,

                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,

                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),

                          color: primary.withValues(alpha: 0.10),
                        ),

                        child: Icon(Icons.favorite_rounded, color: primary),
                      ),

                      const SizedBox(width: 14),

                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,

                          children: [
                            Text(
                              'Keep going',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            SizedBox(height: 3),

                            Text(
                              'Small steps still count.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),

                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 15,
                        color: Colors.black38,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/prayer_model.dart';
import '../services/prayer_service.dart';
import 'glass_card.dart';

class PrayerTile extends StatelessWidget {
  const PrayerTile({
    super.key,
    required this.prayer,
    required this.time,
    required this.completed,
    this.isNext = false,
    this.onToggle,
  });

  final Prayer prayer;
  final DateTime? time;
  final bool completed;
  final bool isNext;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;

    final primary = theme.colorScheme.primary;

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
      borderRadius: BorderRadius.circular(24),
      opacity: isNext ? (isDark ? 0.10 : 0.48) : (isDark ? 0.055 : 0.32),

      child: Row(
        children: [
          // ─────────────────────────────
          // PRAYER ICON
          // ─────────────────────────────

          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: completed
                  ? primary.withValues(alpha: 0.16)
                  : primary.withValues(alpha: 0.08),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                prayer.icon,
                key: ValueKey(completed),
                size: 21,
                color: completed
                    ? primary
                    : isDark
                    ? Colors.white70
                    : Colors.black54,
              ),
            ),
          ),

          const SizedBox(width: 14),

          // ─────────────────────────────
          // PRAYER INFORMATION
          // ─────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        prayer.label,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),

                    if (isNext) ...[
                      const SizedBox(width: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: primary.withValues(alpha: 0.10),
                        ),
                        child: Text(
                          'NEXT',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1,
                            color: primary,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 4),

                Text(
                  PrayerService.formatTime(time),
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white38 : Colors.black45,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // ─────────────────────────────
          // COMPLETION BUTTON
          // ─────────────────────────────
          if (prayer.isObligatory)
            Semantics(
              button: true,
              enabled: onToggle != null,
              toggled: completed,
              label:
                  'Mark ${prayer.label} as ${completed ? 'incomplete' : 'complete'}',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,

                  width: 40,
                  height: 40,

                  decoration: BoxDecoration(
                    shape: BoxShape.circle,

                    color: completed
                        ? primary
                        : isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.black.withValues(alpha: 0.045),

                    border: Border.all(
                      width: 1,
                      color: completed
                          ? primary
                          : isDark
                          ? Colors.white.withValues(alpha: 0.12)
                          : Colors.black.withValues(alpha: 0.08),
                    ),

                    boxShadow: completed
                        ? [
                            BoxShadow(
                              color: primary.withValues(alpha: 0.30),
                              blurRadius: 16,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),

                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (child, animation) {
                      return ScaleTransition(scale: animation, child: child);
                    },
                    child: completed
                        ? const Icon(
                            Icons.check_rounded,
                            key: ValueKey('completed'),
                            size: 22,
                            color: Colors.white,
                          )
                        : Icon(
                            Icons.add_rounded,
                            key: const ValueKey('not_completed'),
                            size: 22,
                            color: isDark ? Colors.white54 : Colors.black45,
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}


import 'dart:ui';

import 'package:flutter/material.dart';

class GlassBackground extends StatelessWidget {
  final Widget child;

  const GlassBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    final primary = theme.colorScheme.primary;
    final tertiary = theme.colorScheme.tertiary;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,

          colors: isDark
              ? const [
                  Color(0xFF11100F),
                  Color(0xFF171513),
                  Color(0xFF100F0E),
                ]
              : const [
                  Color(0xFFF7F4EF),
                  Color(0xFFF1ECE6),
                  Color(0xFFF8F5F1),
                ],
        ),
      ),

      child: Stack(
        children: [
          // ─────────────────────────────
          // LARGE TOP WARM GLOW
          // ─────────────────────────────

          Positioned(
            top: -190,
            right: -130,
            child: _GlowOrb(
              size: 430,
              color: primary.withValues(
                alpha: isDark ? 0.12 : 0.085,
              ),
              blur: 85,
            ),
          ),

          // ─────────────────────────────
          // SOFT MAUVE GLOW
          // ─────────────────────────────

          Positioned(
            top: 250,
            left: -190,
            child: _GlowOrb(
              size: 390,
              color: tertiary.withValues(
                alpha: isDark ? 0.075 : 0.055,
              ),
              blur: 90,
            ),
          ),

          // ─────────────────────────────
          // LOWER WARM GLOW
          // ─────────────────────────────

          Positioned(
            bottom: -210,
            right: -150,
            child: _GlowOrb(
              size: 430,
              color: primary.withValues(
                alpha: isDark ? 0.07 : 0.045,
              ),
              blur: 95,
            ),
          ),

          // ─────────────────────────────
          // TINY ATMOSPHERIC LIGHT
          // ─────────────────────────────

          Positioned(
            top: 120,
            left: 90,
            child: _GlowOrb(
              size: 170,
              color: Colors.white.withValues(
                alpha: isDark ? 0.018 : 0.10,
              ),
              blur: 70,
            ),
          ),

          // ─────────────────────────────
          // VERY SUBTLE OVERALL SOFTENING
          // ─────────────────────────────

          Positioned.fill(
            child: IgnorePointer(
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: 0.5,
                  sigmaY: 0.5,
                ),
                child: Container(
                  color: Colors.transparent,
                ),
              ),
            ),
          ),

          child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;
  final double blur;

  const _GlowOrb({
    required this.size,
    required this.color,
    required this.blur,
  });

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(
        sigmaX: blur,
        sigmaY: blur,
      ),

      child: Container(
        width: size,
        height: size,

        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
        ),
      ),
    );
  }
}

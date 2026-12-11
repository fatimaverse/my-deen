import 'dart:ui';

import 'package:flutter/material.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final double opacity;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.opacity = 0.12,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final primary = theme.colorScheme.primary;

    return ClipRRect(
      borderRadius: borderRadius,

      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),

        child: Container(
          padding: padding,

          decoration: BoxDecoration(
            borderRadius: borderRadius,

            // Main frosted surface
            color: isDark
                ? Colors.white.withValues(alpha: opacity)
                : Colors.white.withValues(
                    alpha: (opacity + 0.14).clamp(0.0, 1.0),
                  ),

            // Thin glass edge
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : Colors.white.withValues(alpha: 0.72),
              width: 1.0,
            ),

            // Floating shadow
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.075),
                blurRadius: 35,
                spreadRadius: -10,
                offset: const Offset(0, 18),
              ),

              // Very soft colored atmospheric glow
              BoxShadow(
                color: primary.withValues(alpha: isDark ? 0.045 : 0.025),
                blurRadius: 40,
                spreadRadius: -12,
                offset: const Offset(0, 4),
              ),
            ],
          ),

          child: Stack(
            children: [
              Material(
                type: MaterialType.transparency,
                textStyle: DefaultTextStyle.of(context).style,
                child: child,
              ),

              // ─────────────────────────
              // TOP GLASS REFLECTION
              // ─────────────────────────
              Positioned(
                top: 0,
                left: 10,
                right: 10,
                child: IgnorePointer(
                  child: Container(
                    height: 1.2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white.withValues(alpha: isDark ? 0.20 : 0.60),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ─────────────────────────
              // SUBTLE CORNER REFLECTION
              // ─────────────────────────
              Positioned(
                top: -30,
                right: -30,
                child: IgnorePointer(
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withValues(alpha: isDark ? 0.035 : 0.16),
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
      ),
    );
  }
}

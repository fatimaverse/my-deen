import 'package:flutter/material.dart';

import 'glass_card.dart';

class InteractiveGlassCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final double opacity;
  final VoidCallback? onTap;

  const InteractiveGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = const BorderRadius.all(
      Radius.circular(24),
    ),
    this.opacity = 0.12,
    this.onTap,
  });

  @override
  State<InteractiveGlassCard> createState() =>
      _InteractiveGlassCardState();
}

class _InteractiveGlassCardState
    extends State<InteractiveGlassCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted) return;

    setState(() {
      _pressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,

      onTapDown: (_) => _setPressed(true),

      onTapUp: (_) => _setPressed(false),

      onTapCancel: () => _setPressed(false),

      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(
          milliseconds: 140,
        ),
        curve: Curves.easeOutCubic,

        child: AnimatedContainer(
          duration: const Duration(
            milliseconds: 180,
          ),
          curve: Curves.easeOutCubic,

          transform: Matrix4.translationValues(
            0,
            _pressed ? 2 : 0,
            0,
          ),

          child: GlassCard(
            padding: widget.padding,
            borderRadius: widget.borderRadius,
            opacity: widget.opacity,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
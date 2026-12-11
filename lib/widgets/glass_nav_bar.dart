
import 'dart:ui';

import 'package:flutter/material.dart';

class GlassNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  const GlassNavBar({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  static const List<_NavItem> _items = [
    _NavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    _NavItem(
      icon: Icons.mosque_outlined,
      activeIcon: Icons.mosque_rounded,
      label: 'Prayer',
    ),
    _NavItem(
      icon: Icons.menu_book_outlined,
      activeIcon: Icons.menu_book_rounded,
      label: 'Quran',
    ),
    _NavItem(
      icon: Icons.favorite_border_rounded,
      activeIcon: Icons.favorite_rounded,
      label: 'Duas',
    ),
    _NavItem(
      icon: Icons.more_horiz_rounded,
      activeIcon: Icons.more_horiz_rounded,
      label: 'More',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark =
        theme.brightness == Brightness.dark;

    final primary = theme.colorScheme.primary;

    return ClipRRect(
      borderRadius: BorderRadius.circular(34),

      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 30,
          sigmaY: 30,
        ),

        child: Container(
          height: 76,

          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 7,
          ),

          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(34),

            // Frosted surface
            color: isDark
                ? Colors.white.withValues(
                    alpha: 0.085,
                  )
                : Colors.white.withValues(
                    alpha: 0.62,
                  ),

            // Glass border
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(
                      alpha: 0.16,
                    )
                  : Colors.white.withValues(
                      alpha: 0.82,
                    ),
              width: 1,
            ),

            // Floating shadow + soft glow
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: isDark ? 0.34 : 0.10,
                ),
                blurRadius: 35,
                spreadRadius: -7,
                offset: const Offset(0, 16),
              ),

              BoxShadow(
                color: primary.withValues(
                  alpha: isDark ? 0.055 : 0.035,
                ),
                blurRadius: 35,
                spreadRadius: -10,
              ),
            ],
          ),

          child: Stack(
            children: [
              // Top glass reflection
              Positioned(
                top: 0,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          Colors.white.withValues(
                            alpha:
                                isDark ? 0.20 : 0.65,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceAround,

                children: List.generate(
                  _items.length,
                  (index) {
                    return _NavButton(
                      item: _items[index],
                      selected:
                          selectedIndex == index,
                      primary: primary,
                      isDark: isDark,
                      onTap: () =>
                          onItemSelected(index),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final Color primary;
  final bool isDark;
  final VoidCallback onTap;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.primary,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,

        child: AnimatedContainer(
          duration:
              const Duration(milliseconds: 260),

          curve: Curves.easeOutCubic,

          margin:
              const EdgeInsets.symmetric(
            horizontal: 3,
          ),

          decoration: BoxDecoration(
            borderRadius:
                BorderRadius.circular(23),

            color: selected
                ? primary.withValues(
                    alpha:
                        isDark ? 0.16 : 0.105,
                  )
                : Colors.transparent,

            border: selected
                ? Border.all(
                    color: primary.withValues(
                      alpha:
                          isDark ? 0.12 : 0.10,
                    ),
                  )
                : null,

            boxShadow: selected
                ? [
                    BoxShadow(
                      color: primary.withValues(
                        alpha:
                            isDark ? 0.13 : 0.075,
                      ),
                      blurRadius: 20,
                      spreadRadius: -5,
                      offset:
                          const Offset(0, 5),
                    ),
                  ]
                : null,
          ),

          child: Column(
            mainAxisAlignment:
                MainAxisAlignment.center,

            children: [
              AnimatedScale(
                scale:
                    selected ? 1.10 : 1.0,

                duration:
                    const Duration(
                  milliseconds: 240,
                ),

                curve: Curves.easeOutBack,

                child: Icon(
                  selected
                      ? item.activeIcon
                      : item.icon,

                  size:
                      selected ? 23 : 21,

                  color: selected
                      ? primary
                      : isDark
                          ? Colors.white54
                          : Colors.black45,
                ),
              ),

              const SizedBox(height: 4),

              AnimatedDefaultTextStyle(
                duration:
                    const Duration(
                  milliseconds: 200,
                ),

                style: TextStyle(
                  fontSize:
                      selected ? 10 : 9,

                  fontWeight: selected
                      ? FontWeight.w600
                      : FontWeight.w500,

                  color: selected
                      ? primary
                      : isDark
                          ? Colors.white38
                          : Colors.black38,
                ),

                child: Text(
                  item.label,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../theme/sakinah_tokens.dart';

class SakinahNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final String languageCode;

  const SakinahNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.languageCode,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final items = _labels(languageCode);

    Widget bar = Container(
      decoration: BoxDecoration(
        color: palette.navBackground,
        border: Border(
          top: BorderSide(color: palette.border, width: 0.8),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              for (int i = 0; i < items.length; i++)
                Expanded(
                  child: SakinahPressScale(
                    onTap: () => onTap(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          currentIndex == i
                              ? items[i].activeIcon
                              : items[i].icon,
                          size: 22,
                          color: currentIndex == i
                              ? palette.accent
                              : palette.textTertiary,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          items[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SakinahType.ui(
                            size: 11,
                            weight: currentIndex == i
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: currentIndex == i
                                ? palette.accent
                                : palette.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (palette.useGlass) {
      bar = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: bar,
        ),
      );
    }
    return bar;
  }

  List<({String label, IconData icon, IconData activeIcon})> _labels(String lang) {
    return switch (lang) {
      'en' => const [
          (
            label: 'Today',
            icon: CupertinoIcons.sun_max,
            activeIcon: CupertinoIcons.sun_max_fill,
          ),
          (
            label: 'Mushaf',
            icon: CupertinoIcons.book,
            activeIcon: CupertinoIcons.book_fill,
          ),
          (
            label: 'Wirdi',
            icon: CupertinoIcons.circle_grid_hex,
            activeIcon: CupertinoIcons.circle_grid_hex_fill,
          ),
          (
            label: 'Zad',
            icon: CupertinoIcons.compass,
            activeIcon: CupertinoIcons.compass_fill,
          ),
        ],
      'tr' => const [
          (
            label: 'Bugün',
            icon: CupertinoIcons.sun_max,
            activeIcon: CupertinoIcons.sun_max_fill,
          ),
          (
            label: 'Mushaf',
            icon: CupertinoIcons.book,
            activeIcon: CupertinoIcons.book_fill,
          ),
          (
            label: 'Virdim',
            icon: CupertinoIcons.circle_grid_hex,
            activeIcon: CupertinoIcons.circle_grid_hex_fill,
          ),
          (
            label: 'Zad',
            icon: CupertinoIcons.compass,
            activeIcon: CupertinoIcons.compass_fill,
          ),
        ],
      _ => const [
          (
            label: 'اليوم',
            icon: CupertinoIcons.sun_max,
            activeIcon: CupertinoIcons.sun_max_fill,
          ),
          (
            label: 'المصحف',
            icon: CupertinoIcons.book,
            activeIcon: CupertinoIcons.book_fill,
          ),
          (
            label: 'وِردي',
            icon: CupertinoIcons.circle_grid_hex,
            activeIcon: CupertinoIcons.circle_grid_hex_fill,
          ),
          (
            label: 'الزاد',
            icon: CupertinoIcons.compass,
            activeIcon: CupertinoIcons.compass_fill,
          ),
        ],
    };
  }
}

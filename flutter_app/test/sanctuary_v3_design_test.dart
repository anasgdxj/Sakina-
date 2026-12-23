import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sanctuary_v3_tokens.dart';
import 'package:sakeenah/ui/widgets/sanctuary_bottom_nav.dart';

void main() {
  group('SanctuaryV3Palette WCAG contrast', () {
    for (final entry in <String, SanctuaryV3Palette>{
      'light': SanctuaryV3Palette.light,
      'dark': SanctuaryV3Palette.dark,
    }.entries) {
      test('${entry.key} palette meets AA+ contrast for text, buttons, and selected chips', () {
        final palette = entry.value;

        expect(sanctuaryContrastRatio(palette.ink, palette.canvas), greaterThanOrEqualTo(7.0));
        expect(sanctuaryContrastRatio(palette.ink, palette.surface), greaterThanOrEqualTo(7.0));
        expect(sanctuaryContrastRatio(palette.mutedInk, palette.canvas), greaterThanOrEqualTo(4.5));
        expect(sanctuaryContrastRatio(palette.mutedInk, palette.surface), greaterThanOrEqualTo(4.5));
        expect(sanctuaryContrastRatio(palette.onEmerald, palette.emerald), greaterThanOrEqualTo(4.5));
        expect(sanctuaryContrastRatio(palette.onClay, palette.clay), greaterThanOrEqualTo(4.5));

        final chipTheme = palette.chipTheme();
        expect(
          sanctuaryContrastRatio(chipTheme.checkmarkColor!, chipTheme.selectedColor!),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          sanctuaryContrastRatio(chipTheme.secondaryLabelStyle!.color!, chipTheme.selectedColor!),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });

  group('SanctuaryBottomNavBar', () {
    const destinations = <SanctuaryNavDestination>[
      SanctuaryNavDestination(
        label: 'الرئيسية',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      SanctuaryNavDestination(
        label: 'القرآن',
        icon: Icons.menu_book_outlined,
        selectedIcon: Icons.menu_book_rounded,
      ),
      SanctuaryNavDestination(
        label: 'القبلة',
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
      ),
      SanctuaryNavDestination(
        label: 'الأذكار',
        icon: Icons.spa_outlined,
        selectedIcon: Icons.spa_rounded,
        badgeCount: 1,
      ),
      SanctuaryNavDestination(
        label: 'المزيد',
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
      ),
    ];

    testWidgets('renders all Arabic RTL destinations and dispatches selection', (tester) async {
      var selected = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: SanctuaryV3Palette.light.toThemeData(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  body: const Center(child: Text('محتوى')),
                  bottomNavigationBar: SanctuaryBottomNavBar(
                    destinations: destinations,
                    selectedIndex: selected,
                    onSelect: (index) => setState(() => selected = index),
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('الرئيسية'), findsOneWidget);
      expect(find.text('القرآن'), findsOneWidget);
      expect(find.text('القبلة'), findsOneWidget);
      expect(find.text('الأذكار'), findsOneWidget);
      expect(find.text('المزيد'), findsOneWidget);

      await tester.tap(find.text('القرآن'));
      await tester.pumpAndSettle();
      expect(selected, 1);

      await tester.tap(find.text('الأذكار'));
      await tester.pumpAndSettle();
      expect(selected, 3);
    });

    testWidgets('renders cleanly in dark mode without overflow on narrow phones', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: SanctuaryV3Palette.dark.toThemeData(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: const SizedBox.shrink(),
              bottomNavigationBar: SanctuaryBottomNavBar(
                destinations: destinations,
                selectedIndex: 2,
                onSelect: (_) {},
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}

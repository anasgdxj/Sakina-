import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakeenah/app/sakeenah_v4_shell.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';

void main() {
  testWidgets('the three-world dock exposes labels, button roles and selection',
      (tester) async {
    final semanticsHandle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          home: SakeenahV4Shell(
            locale: const Locale('ar'),
            themeMode: SakeenahThemeMode.obsidianNight,
            onLocaleChanged: (_) {},
            onThemeModeChanged: (_) {},
          ),
        ),
      );
      await tester.pump();

      void expectDockItem(
        String label,
        String worldId, {
        required bool selected,
      }) {
        final item = find.byKey(ValueKey<String>('world-dock-$worldId'));
        expect(item, findsOneWidget);
        final node = tester.getSemantics(item);
        expect(node.label, label);
        expect(node.hasFlag(SemanticsFlag.isButton), isTrue);
        expect(node.hasFlag(SemanticsFlag.isSelected), selected);
      }

      expectDockItem('الآن', 'home', selected: true);
      expectDockItem('العبادة', 'worship', selected: false);
      expectDockItem('الزاد', 'provisions', selected: false);

      final worshipHitTarget = find.ancestor(
        of: find.text('العبادة').last,
        matching: find.byType(InkWell),
      ).first;
      expect(tester.getRect(worshipHitTarget).height, greaterThanOrEqualTo(48));

      await tester.tap(find.text('العبادة').last);
      await tester.pump(const Duration(milliseconds: 250));

      expectDockItem('الآن', 'home', selected: false);
      expectDockItem('العبادة', 'worship', selected: true);
    } finally {
      semanticsHandle.dispose();
    }
  });
}

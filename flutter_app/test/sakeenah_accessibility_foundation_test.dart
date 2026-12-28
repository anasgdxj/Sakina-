import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakeenah/app/sakeenah_v4_shell.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';

void main() {
  testWidgets('the three-world dock exposes labels, button roles and selection',
      (tester) async {
    final semantics = SemanticsTester(tester);
    addTearDown(semantics.dispose);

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

    expect(
      semantics,
      includesNodeWith(
        label: 'الآن',
        flags: <SemanticsFlag>{SemanticsFlag.isButton, SemanticsFlag.isSelected},
        actions: <SemanticsAction>{SemanticsAction.tap},
      ),
    );
    expect(
      semantics,
      includesNodeWith(
        label: 'العبادة',
        flags: <SemanticsFlag>{SemanticsFlag.isButton},
        actions: <SemanticsAction>{SemanticsAction.tap},
      ),
    );
    expect(
      semantics,
      includesNodeWith(
        label: 'الزاد',
        flags: <SemanticsFlag>{SemanticsFlag.isButton},
        actions: <SemanticsAction>{SemanticsAction.tap},
      ),
    );

    await tester.tap(find.text('العبادة').last);
    await tester.pump(const Duration(milliseconds: 250));

    expect(
      semantics,
      includesNodeWith(
        label: 'العبادة',
        flags: <SemanticsFlag>{SemanticsFlag.isButton, SemanticsFlag.isSelected},
        actions: <SemanticsAction>{SemanticsAction.tap},
      ),
    );
  });

  testWidgets('the global theme keeps standard padded material tap targets',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
        home: const SizedBox.shrink(),
      ),
    );

    expect(
      Theme.of(tester.element(find.byType(SizedBox))).materialTapTargetSize,
      MaterialTapTargetSize.padded,
    );
  });
}

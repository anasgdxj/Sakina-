import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/design/sakeenah_v4_tokens.dart';
import '../lib/features/worship/hajj/hajj_umrah_guide_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Future<void> scrollToReferences(WidgetTester tester) async {
    final scrollable = find.byType(CustomScrollView);
    expect(scrollable, findsOneWidget);
    for (var attempt = 0; attempt < 6; attempt++) {
      await tester.drag(scrollable, const Offset(0, -700));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('Umrah official references use a real line break', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HajjUmrahGuideScreen(
          palette: SakeenahV4Palette.light,
          isArabic: true,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await scrollToReferences(tester);

    final referencesFinder = find.byWidgetPredicate(
      (widget) => widget is SelectableText && (widget.data?.contains('Nusuk') ?? false),
    );
    expect(referencesFinder, findsOneWidget);
    final references = tester.widget<SelectableText>(referencesFinder);

    expect(references.data, contains('\n'));
    expect(references.data, isNot(contains(r'\n')));
    expect(references.data, contains('Nusuk'));
    expect(references.data, contains('وزارة الحج والعمرة'));
  });

  testWidgets('Hajj official reference remains visible after switching', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HajjUmrahGuideScreen(
          palette: SakeenahV4Palette.light,
          isArabic: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('الحج'));
    await tester.pumpAndSettle();
    await scrollToReferences(tester);

    final referencesFinder = find.byWidgetPredicate(
      (widget) =>
          widget is SelectableText &&
          (widget.data?.contains('Awareness-Guides') ?? false),
    );
    expect(referencesFinder, findsOneWidget);
    final references = tester.widget<SelectableText>(referencesFinder);

    expect(
      references.data,
      contains('https://haj.gov.sa/en/Awareness-Center/Awareness-Guides'),
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/ui_v2/services/sakinah_v2_controller.dart';
import '../lib/ui_v2/widgets/sakinah_floating_island.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('all 30 floating dhikr styles are free and selectable', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = SakinahV2Controller();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SakinahFloatingIsland(controller: controller),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('sakinah-island-controls')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('sakinah-island-style-picker')));
    await tester.pumpAndSettle();

    expect(find.text('30 نمطاً • جميعها مجانية'), findsOneWidget);
    expect(find.text('الكلاسيكية • 15 نمطاً'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('الذكية • 10 أنماط'),
      360,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('الذكية • 10 أنماط'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('الابتكارية • 5 أنماط'),
      360,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('الابتكارية • 5 أنماط'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('sakinah-style-30')),
      360,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byKey(const ValueKey('sakinah-style-30')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sakinah-island-controls')));
    await tester.pumpAndSettle();

    expect(find.text('30/30'), findsOneWidget);
    controller.dispose();
  });

  testWidgets('floating dhikr controls increment the shared tasbih counter', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = SakinahV2Controller();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SakinahFloatingIsland(controller: controller),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('sakinah-island-controls')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سبّحت  0'));
    await tester.pumpAndSettle();

    expect(find.text('سبّحت  1'), findsOneWidget);
    controller.dispose();
  });
}

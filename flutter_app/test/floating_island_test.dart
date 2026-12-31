import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/ui_v2/services/sakinah_v2_controller.dart';
import '../lib/ui_v2/widgets/sakinah_floating_island.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('free floating island expands and increments the shared tasbih counter', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = SakinahV2Controller();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SakinahFloatingIsland(controller: controller),
          ),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('sakinah-island-collapsed')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sakinah-island-collapsed')));
    await tester.pumpAndSettle();

    expect(find.text('جزيرة سكينة'), findsOneWidget);
    expect(find.text('سبحان الله وبحمده'), findsOneWidget);

    await tester.tap(find.text('سبّحت  0'));
    await tester.pumpAndSettle();

    expect(find.text('سبّحت  1'), findsOneWidget);
    controller.dispose();
  });
}

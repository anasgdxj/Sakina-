import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/ui/widgets/sanctuary_dock_clearance.dart';

void main() {
  testWidgets(
    'phone layouts use compact scroll clearance with the fixed bottom bar',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      double? actualPadding;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              actualPadding = sanctuaryDockBottomPadding(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(actualPadding, kSanctuaryDockExtraClearance);
      expect(actualPadding, 16.0);
    },
  );

  testWidgets('wide layouts reserve a side-rail scroll tail', (tester) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    double? actualPadding;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            actualPadding = sanctuaryDockBottomPadding(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(actualPadding, 32.0);
  });

  testWidgets('custom phone clearance remains configurable', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    double? actualPadding;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            actualPadding = sanctuaryDockBottomPadding(context, extra: 104.0);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(actualPadding, 104.0);
  });
}

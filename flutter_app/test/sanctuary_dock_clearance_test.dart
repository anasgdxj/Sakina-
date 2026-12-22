import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/ui/widgets/sanctuary_dock_clearance.dart';

void main() {
  testWidgets('reserves the floating dock clearance on narrow layouts',
      (tester) async {
    late double actual;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
          viewPadding: EdgeInsets.only(bottom: 24),
        ),
        child: Builder(
          builder: (context) {
            actual = sanctuaryDockBottomPadding(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(actual, 24 + kSanctuaryDockExtraClearance);
  });

  testWidgets('uses compact clearance when the dock becomes a side rail',
      (tester) async {
    late double actual;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(800, 900),
          viewPadding: EdgeInsets.only(bottom: 24),
        ),
        child: Builder(
          builder: (context) {
            actual = sanctuaryDockBottomPadding(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(actual, 24 + 32);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/ui/widgets/dhikr_sphere.dart';

void main() {
  testWidgets('Dhikr Sphere shows the shared counter and responds to tapping', (tester) async {
    var taps = 0;
    final palette = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.clayLight,
      platformBrightness: Brightness.light,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DhikrSphere(
            palette: palette,
            count: 12,
            target: 33,
            animationSeed: 1,
            onTap: () => taps++,
          ),
        ),
      ),
    );
    expect(find.text('12'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('dhikr-sphere-tap')));
    expect(taps, 1);
  });
}

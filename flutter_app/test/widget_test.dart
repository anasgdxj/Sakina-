import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/ui_v2/sakinah_v2_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SakinahV2App boots with 4 tabs and interactive Tasbih', (tester) async {
    await tester.pumpWidget(const SakinahV2App());
    await tester.pumpAndSettle();

    expect(find.text('اليوم'), findsWidgets);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('وِردي'), findsOneWidget);
    expect(find.text('الزاد'), findsOneWidget);

    await tester.tap(find.text('وِردي'));
    await tester.pumpAndSettle();
    expect(find.text('المسبحة التفاعلية'), findsOneWidget);
  });

  test('Chrono colors shift by time while explicit themes remain available', () {
    final dawn = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.system,
      platformBrightness: Brightness.light,
      now: DateTime(2026, 6, 16, 7),
    );
    final daylight = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.system,
      platformBrightness: Brightness.light,
      now: DateTime(2026, 6, 16, 13),
    );
    final night = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.system,
      platformBrightness: Brightness.light,
      now: DateTime(2026, 6, 16, 22),
    );
    final forcedNight = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.obsidianNight,
      platformBrightness: Brightness.light,
      now: DateTime(2026, 6, 16, 13),
    );

    expect(dawn.isDark, isFalse);
    expect(daylight.period, SakeenahChronoPhase.daylight);
    expect(night.isDark, isTrue);
    expect(forcedNight.isDark, isTrue);
    expect(dawn.carmine, isNot(daylight.carmine));
    expect(night.canvas, isNot(dawn.canvas));
  });
}

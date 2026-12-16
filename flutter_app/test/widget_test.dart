import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('The three Sakeenah worlds and their nested paths render', (tester) async {
    await tester.pumpWidget(const SakeenahFlutterApp());
    await tester.pumpAndSettle();

    expect(find.text('سَكِينَة'), findsOneWidget);
    expect(find.text('اللحظة'), findsOneWidget);
    expect(find.text('المصحف والأثر'), findsOneWidget);
    expect(find.text('المرصد والسكينة'), findsOneWidget);

    await tester.tap(find.text('المصحف والأثر'));
    await tester.pumpAndSettle();
    expect(find.text('السِفْرُ القرآني'), findsOneWidget);

    await tester.tap(find.text('المرصد والسكينة'));
    await tester.pumpAndSettle();
    expect(find.text('مرصد المواقيت والقبلة'), findsOneWidget);

    await tester.tap(find.text('السكينة والذكر'));
    await tester.pumpAndSettle();
    expect(find.text('الأذكار والمسبحة اللمسية'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.text('0'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.text('اللحظة'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.text('الهوية والنظام'), findsOneWidget);
    expect(find.text('ضوء المحراب'), findsWidgets);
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

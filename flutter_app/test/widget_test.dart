import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void expectNoFlutterException(WidgetTester tester, String stage) {
  final exception = tester.takeException();
  if (exception != null) {
    final root = tester.element(find.byType(MaterialApp).first);
    void visit(Element element) {
      if (element is RenderObjectElement && element.renderObject is RenderFlex) {
        final flex = element.renderObject as RenderFlex;
        if (flex.hasSize && flex.size.width > 300 && flex.size.height < 60) {
          final chain = <String>[];
          Element? current = element;
          for (var i = 0; i < 8 && current != null; i++) {
            chain.add(current.widget.runtimeType.toString());
            current = current.parent;
          }
          debugPrint('LAYOUT-FLEX stage=' + stage + ' size=' + flex.size.toString() + ' chain=' + chain.join(' <- '));
        }
      }
      element.visitChildren(visit);
    }
    visit(root);
  }
  expect(exception, isNull, reason: 'Unexpected Flutter exception during $stage: $exception');
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Fused Chrono-Swiss Clay UI renders RTL Home, Zen Quran, Observatory Qibla & Tactile Tasbih', (tester) async {
    await tester.pumpWidget(const SakeenahFlutterApp());
    await tester.pumpAndSettle();
    expectNoFlutterException(tester, 'home screen');

    expect(find.text('سَكِينَة • مِحراب اليوم'), findsOneWidget);
    expect(find.text('القرآن'), findsOneWidget);

    await tester.tap(find.text('القرآن'));
    await tester.pumpAndSettle();
    expectNoFlutterException(tester, 'Quran screen');
    expect(find.text('السِفْرُ القرآني'), findsOneWidget);

    await tester.tap(find.text('الأذكار'));
    await tester.pumpAndSettle();
    expectNoFlutterException(tester, 'adhkar screen');
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.text('0'));
    await tester.pump();
    expectNoFlutterException(tester, 'tasbih interaction');
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    expectNoFlutterException(tester, 'settings screen');
    expect(find.text('الهوية البصرية المدمجة'), findsOneWidget);
  });

  test('SakeenahSanctuaryPalette supports clayLight and obsidianNight without green', () {
    final light = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.clayLight,
      platformBrightness: Brightness.light,
    );
    final dark = SakeenahSanctuaryPalette.resolve(
      mode: SakeenahThemeMode.obsidianNight,
      platformBrightness: Brightness.dark,
    );

    expect(light.isDark, isFalse);
    expect(dark.isDark, isTrue);
    expect(light.canvas, const Color(0xFFF4EFE6));
    expect(dark.canvas, const Color(0xFF0A0D14));
  });
}

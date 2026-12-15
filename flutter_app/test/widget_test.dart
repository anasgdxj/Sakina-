import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    const native = MethodChannel('com.aistudio.sakeenah/native');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(native, (call) async {
      switch (call.method) {
        case 'getHabitLogs':
        case 'updateHabitLog':
        case 'getCustomDhikrs':
        case 'getDhikrBookmarks':
        case 'addCustomDhikr':
        case 'incrementCustomDhikr':
        case 'deleteCustomDhikr':
        case 'addDhikrBookmark':
        case 'deleteDhikrBookmark':
          return <Map<String, Object?>>[];
        case 'getGoogleAccountStatus':
          return <String, Object?>{'signedIn': false};
        default:
          return null;
      }
    });
  });

  testWidgets('Fused Chrono-Swiss Clay UI renders RTL Home, Zen Quran, Observatory Qibla & Tactile Tasbih', (tester) async {
    await tester.pumpWidget(const SakeenahFlutterApp());
    await tester.pumpAndSettle();

    expect(find.text('سَكِينَة • مِحراب اليوم'), findsOneWidget);
    expect(find.text('القرآن'), findsOneWidget);

    await tester.tap(find.text('القرآن'));
    await tester.pumpAndSettle();
    expect(find.text('السِفْرُ القرآني'), findsOneWidget);
    expect(find.textContaining('مراجعة الحفظ الآن'), findsOneWidget);

    await tester.tap(find.text('الأذكار'));
    await tester.pumpAndSettle();
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.text('0'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.text('المزيد'));
    await tester.pumpAndSettle();
    expect(find.text('المزيد من سكينة'), findsOneWidget);

    await tester.tap(find.text('المساعد البحثي'));
    await tester.pumpAndSettle();
    expect(find.text('المساعد البحثي'), findsOneWidget);

    await tester.tap(find.text('المزيد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('متابعة العادات'));
    await tester.pumpAndSettle();
    expect(find.text('متابعة العادات'), findsOneWidget);

    await tester.tap(find.text('المزيد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مصمم بطاقات المشاركة'));
    await tester.pumpAndSettle();
    expect(find.text('مصمم بطاقات المشاركة'), findsOneWidget);

    await tester.tap(find.text('المزيد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.text('الهوية البصرية المدمجة'), findsOneWidget);
  });


  testWidgets('selected dark theme survives an app restart', (tester) async {
    await tester.pumpWidget(const SakeenahFlutterApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('المزيد'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المرصد الليلي'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_theme_mode'), 'obsidian_night');
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    // Simulate a fresh Flutter process using the same persisted preferences.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(SakeenahFlutterApp(
      initialThemeMode: SakeenahThemeMode.fromId(
        prefs.getString('app_theme_mode'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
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

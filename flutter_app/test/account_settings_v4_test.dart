import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/features/account/account_screen.dart';

const _native = MethodChannel('com.aistudio.sakeenah/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final calls = <MethodCall>[];
  var quietHours = <String, dynamic>{
    'enabled': false,
    'startMinute': 22 * 60,
    'endMinute': 7 * 60,
    'allowPrayerReminders': true,
  };

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = true;
    calls.clear();
    quietHours = <String, dynamic>{
      'enabled': false,
      'startMinute': 22 * 60,
      'endMinute': 7 * 60,
      'allowPrayerReminders': true,
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getGoogleAccountStatus':
          return <String, dynamic>{'signedIn': false};
        case 'getQuietHoursSettings':
          return Map<String, dynamic>.from(quietHours);
        case 'saveQuietHoursSettings':
          quietHours = Map<String, dynamic>.from(call.arguments as Map);
          return Map<String, dynamic>.from(quietHours);
        default:
          return null;
      }
    });
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_native, null);
  });

  testWidgets('reflects language and appearance choices immediately',
      (tester) async {
    final localeChanges = <Locale>[];
    final themeChanges = <SakeenahThemeMode>[];
    final materialStyleChanges = <SakeenahMaterialStyle>[];

    await tester.pumpWidget(MaterialApp(
      home: SakeenahAccountScreen(
        locale: const Locale('ar'),
        themeMode: SakeenahThemeMode.system,
        materialStyle: SakeenahMaterialStyle.flat,
        onMaterialStyleChanged: materialStyleChanges.add,
        onLocaleChanged: localeChanges.add,
        onThemeModeChanged: themeChanges.add,
      ),
    ));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('English'));
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(localeChanges, [const Locale('en')]);
    final localeTile = find.ancestor(
      of: find.text('English'),
      matching: find.byType(RadioListTile<String>),
    );
    expect(tester.widget<RadioListTile<String>>(localeTile.first).groupValue, 'en');

    await tester.ensureVisible(find.text('Dark'));
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(themeChanges, [SakeenahThemeMode.obsidianNight]);
    final nightTile = find.ancestor(
      of: find.text('Dark'),
      matching: find.byType(RadioListTile<SakeenahThemeMode>),
    );
    expect(
      tester.widget<RadioListTile<SakeenahThemeMode>>(nightTile.first).groupValue,
      SakeenahThemeMode.obsidianNight,
    );

    await tester.ensureVisible(find.text('Glass surfaces'));
    await tester.tap(find.text('Glass surfaces'));
    await tester.pumpAndSettle();

    expect(materialStyleChanges, [SakeenahMaterialStyle.glass]);
    expect(themeChanges, [SakeenahThemeMode.obsidianNight]);
    final glassSurfaceTile = find.ancestor(
      of: find.text('Glass surfaces'),
      matching: find.byType(RadioListTile<SakeenahMaterialStyle>),
    );
    expect(
      tester.widget<RadioListTile<SakeenahMaterialStyle>>(glassSurfaceTile.first).groupValue,
      SakeenahMaterialStyle.glass,
    );
  });

  testWidgets('loads and persists quiet-hours settings through Android DataStore',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SakeenahAccountScreen(
        locale: const Locale('ar'),
        themeMode: SakeenahThemeMode.system,
        onLocaleChanged: (_) {},
        onThemeModeChanged: (_) {},
      ),
    ));
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('ساعات الهدوء'),
      360,
      scrollable: scrollable,
    );
    await tester.ensureVisible(find.byKey(const Key('quiet-hours-toggle')));
    expect(find.byKey(const Key('quiet-hours-toggle')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quiet-hours-toggle')));
    await tester.pumpAndSettle();

    final firstSave = calls.lastWhere(
      (call) => call.method == 'saveQuietHoursSettings',
    );
    expect(firstSave.arguments, {
      'enabled': true,
      'startMinute': 22 * 60,
      'endMinute': 7 * 60,
      'allowPrayerReminders': true,
    });
    expect(quietHours['enabled'], isTrue);

    await tester.ensureVisible(
      find.byKey(const Key('quiet-hours-prayer-exemption-toggle')),
    );
    await tester.tap(
      find.byKey(const Key('quiet-hours-prayer-exemption-toggle')),
    );
    await tester.pumpAndSettle();

    final lastSave = calls.lastWhere(
      (call) => call.method == 'saveQuietHoursSettings',
    );
    expect(lastSave.arguments, {
      'enabled': true,
      'startMinute': 22 * 60,
      'endMinute': 7 * 60,
      'allowPrayerReminders': false,
    });
    expect(quietHours['allowPrayerReminders'], isFalse);

    expect(
      calls.where((call) => call.method == 'getQuietHoursSettings'),
      hasLength(1),
    );
  });

  testWidgets('manual backup and restore are not exposed in account settings',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: SakeenahAccountScreen(
        locale: const Locale('ar'),
        themeMode: SakeenahThemeMode.system,
        onLocaleChanged: (_) {},
        onThemeModeChanged: (_) {},
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('بياناتك والنسخ الاحتياطي'), findsNothing);
    expect(find.text('إنشاء نسخة احتياطية'), findsNothing);
    expect(find.text('استعادة من ملف'), findsNothing);
    expect(
      calls.where((call) =>
          call.method == 'exportBackup' || call.method == 'importBackup'),
      isEmpty,
    );
  });

}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/worship/quran/quran_reader_screen.dart';

const _nativeChannel = MethodChannel('com.aistudio.sakeenah/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = true;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, null);
  });

  testWidgets('shows Tanzil attribution and opens the official source link',
      (tester) async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'getQuranBookmarks':
          return <String>[];
        case 'getPersonalProgressSnapshot':
          return <String, dynamic>{
            'lastReadSurah': 1,
            'lastReadAyah': 1,
            'tasbihTotalCount': 0,
            'dailyQuranGoalPages': 4,
          };
        case 'openTanzilSource':
          return true;
        default:
          return null;
      }
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SakeenahQuranReaderScreen(
            palette: SakeenahV4Palette.light,
            isArabic: true,
          ),
        ),
      ),
    );
    for (var attempt = 0;
        attempt < 80 &&
            find.text('النص العثماني من مشروع تنزيل (Tanzil)').evaluate().isEmpty;
        attempt++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('النص العثماني من مشروع تنزيل (Tanzil)'), findsOneWidget);
    expect(find.text('Tanzil.net'), findsOneWidget);
    await tester.ensureVisible(find.text('Tanzil.net'));
    await tester.tap(find.text('Tanzil.net'));
    await tester.pump();

    expect(
      calls.where((call) => call.method == 'openTanzilSource'),
      hasLength(1),
    );
  });
}

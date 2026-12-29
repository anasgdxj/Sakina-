import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/worship/prayer/prayer_times_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'prayer_city_name': 'إسطنبول',
      'prayer_latitude': 41.0082,
      'prayer_longitude': 28.9784,
      'prayer_timezone_id': 'Europe/Istanbul',
      'prayer_method': 'DIYANET',
      'prayer_madhab': 'hanafi',
      'prayer_city_user_selected': true,
      'prayer_uses_device_location': false,
      'prayer_reminders_enabled': false,
    });
  });

  testWidgets('shows the five prayers, Imsak, Iftar, and next-prayer countdown',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PrayerTimesScreen(
          palette: SakeenahV4Palette.light,
          isArabic: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    expect(find.text('الصلاة'), findsWidgets);
    expect(find.text('إسطنبول'), findsOneWidget);
    expect(find.text('الصلاة القادمة'), findsOneWidget);
    expect(find.text('الإمساك'), findsOneWidget);
    expect(find.text('الإفطار'), findsOneWidget);

    for (final name in ['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء']) {
      await tester.scrollUntilVisible(
        find.text(name).last,
        170,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(name).last, findsOneWidget);
    }

    await tester.scrollUntilVisible(
      find.text('إعدادات المواقيت'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('طريقة الحساب'), findsOneWidget);
    expect(find.text('مذهب حساب العصر'), findsOneWidget);
    expect(find.text('تنبيهات الصلاة'), findsOneWidget);
  });

  testWidgets('manual city selection saves coordinates and timezone', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PrayerTimesScreen(
          palette: SakeenahV4Palette.light,
          isArabic: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await tester.scrollUntilVisible(
      find.text('اختيار المدينة يدويًا'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('اختيار المدينة يدويًا'));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.scrollUntilVisible(
      find.text('القاهرة'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('القاهرة'), findsOneWidget);
    await tester.tap(find.text('القاهرة').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('prayer_city_name'), 'القاهرة');
    expect(preferences.getDouble('prayer_latitude'), 30.0444);
    expect(preferences.getDouble('prayer_longitude'), 31.2357);
    expect(preferences.getString('prayer_timezone_id'), 'Africa/Cairo');
    expect(preferences.getString('prayer_method'), 'EGYPT');
    expect(preferences.getBool('prayer_city_user_selected'), isTrue);
  });

  testWidgets('does not request current location or notifications on screen entry',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PrayerTimesScreen(
          palette: SakeenahV4Palette.light,
          isArabic: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('prayer_uses_device_location'), isFalse);
    expect(preferences.getBool('prayer_reminders_enabled'), isFalse);
    expect(find.text('استخدام موقعي الحالي'), findsOneWidget);
    expect(find.text('تفعيل تنبيهات الأذان'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_models.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_preferences_store.dart';
import 'package:sakeenah/features/worship/prayer/prayer_times_screen.dart';

class _MemoryPrayerPreferencesStore extends PrayerPreferencesStore {
  PrayerSettings settings;

  _MemoryPrayerPreferencesStore(this.settings);

  @override
  Future<PrayerSettings> load() async => settings;

  @override
  Future<void> save(PrayerSettings next) async {
    settings = next;
  }
}

Future<void> _pumpPrayerScreen(WidgetTester tester) async {
  for (var index = 0; index < 20; index++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Widget _screen(_MemoryPrayerPreferencesStore store) => MaterialApp(
      home: PrayerTimesScreen(
        palette: SakeenahV4Palette.light,
        isArabic: true,
        preferencesStore: store,
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows the five prayers, Imsak, Iftar, and next-prayer countdown',
      (tester) async {
    final store = _MemoryPrayerPreferencesStore(
      PrayerSettings.initial.copyWith(isConfigured: true),
    );

    await tester.pumpWidget(_screen(store));
    await _pumpPrayerScreen(tester);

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
    final store = _MemoryPrayerPreferencesStore(PrayerSettings.initial);

    await tester.pumpWidget(_screen(store));
    await _pumpPrayerScreen(tester);

    await tester.scrollUntilVisible(
      find.text('اختيار المدينة يدويًا'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('اختيار المدينة يدويًا'));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('دمشق'), findsOneWidget);
    await tester.tap(find.text('دمشق'));
    await _pumpPrayerScreen(tester);

    expect(store.settings.cityName, 'دمشق');
    expect(store.settings.latitude, 33.5138);
    expect(store.settings.longitude, 36.2765);
    expect(store.settings.timeZoneId, 'Asia/Damascus');
    expect(store.settings.calculationMethod, PrayerCalculationMethod.muslimWorldLeague);
    expect(store.settings.isConfigured, isTrue);
  });

  testWidgets('does not request current location or notifications on screen entry',
      (tester) async {
    final store = _MemoryPrayerPreferencesStore(PrayerSettings.initial);

    await tester.pumpWidget(_screen(store));
    await _pumpPrayerScreen(tester);

    await tester.scrollUntilVisible(
      find.text('استخدام موقعي الحالي'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(store.settings.usesDeviceLocation, isFalse);
    expect(store.settings.remindersEnabled, isFalse);
    expect(find.text('تفعيل تنبيهات الأذان'), findsOneWidget);
  });
}

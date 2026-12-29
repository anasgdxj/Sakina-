import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/features/account/account_screen.dart';
import 'package:sakeenah/features/now/now_day_repository.dart';
import 'package:sakeenah/features/ramadan_home/ramadan_home.dart';
import 'package:sakeenah/features/ramadan_home/ramadan_today_screen.dart';
import 'package:sakeenah/features/worship/adhkar/adhkar_screen.dart';
import 'package:sakeenah/features/worship/prayer/prayer_times_screen.dart';
import 'package:sakeenah/features/worship/quran/quran_reader_screen.dart';
import 'package:sakeenah/app/sakeenah_v4_shell.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Ramadan home exposes five tabs backed by existing Sakeenah screens', (tester) async {
    const locale = Locale('ar');
    final prayerSnapshot = NowDaySnapshot(
      prayers: const [
        SakeenahPrayerMoment(
          id: 'FAJR',
          nameArabic: 'الفجر',
          nameEnglish: 'Fajr',
          formattedTime: '05:00',
          minuteOfDay: 300,
        ),
        SakeenahPrayerMoment(
          id: 'MAGHRIB',
          nameArabic: 'المغرب',
          nameEnglish: 'Maghrib',
          formattedTime: '18:00',
          minuteOfDay: 1080,
        ),
      ],
      currentLocalMinutes: 600,
      utcOffsetMinutes: 0,
      cityName: 'إسطنبول',
      locationIsExplicit: true,
      hijriDate: null,
      pagesReadToday: 0,
      lastReadSurah: null,
      lastReadAyah: null,
    );

    final shell = SakeenahV4Shell(
      locale: locale,
      themeMode: SakeenahThemeMode.clayLight,
      onLocaleChanged: (_) {},
      onThemeModeChanged: (_) {},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: RamadanHome(
          child: shell,
          ramadanStartDate: DateTime(2027, 2, 8),
          loadPrayerSnapshot: () async => prayerSnapshot,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    final navigation = tester.widget<NavigationBar>(
      find.byKey(const ValueKey<String>('ramadan-bottom-navigation')),
    );
    expect(navigation.destinations.length, 5);
    expect(find.text('اليوم'), findsOneWidget);
    expect(find.text('القرآن'), findsOneWidget);
    expect(find.text('الصلاة'), findsOneWidget);
    expect(find.text('الأذكار'), findsOneWidget);
    expect(find.text('أنا'), findsOneWidget);

    final stacks = tester.widgetList<IndexedStack>(find.byType(IndexedStack));
    final homeStack = stacks.firstWhere((stack) => stack.children.length == 5);
    expect(homeStack.children[0], isA<RamadanTodayScreen>());
    expect(homeStack.children[1], isA<SakeenahQuranReaderScreen>());
    expect(homeStack.children[2], isA<PrayerTimesScreen>());
    expect(homeStack.children[3], isA<SakeenahAdhkarScreen>());
    expect(homeStack.children[4], isA<SakeenahAccountScreen>());

    navigation.onDestinationSelected!(2);
    await tester.pump();
    expect(
      tester.widget<NavigationBar>(
        find.byKey(const ValueKey<String>('ramadan-bottom-navigation')),
      ).selectedIndex,
      2,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}

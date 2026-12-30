import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/now/now_day_repository.dart';
import 'package:sakeenah/features/ramadan_home/ramadan_today_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('shows Ramadan day one and counts down to Maghrib before iftar', (tester) async {
    final prayers = [
      const SakeenahPrayerMoment(
        id: 'FAJR',
        nameArabic: 'الفجر',
        nameEnglish: 'Fajr',
        formattedTime: '05:00',
        minuteOfDay: 300,
      ),
      const SakeenahPrayerMoment(
        id: 'SUNRISE',
        nameArabic: 'الشروق',
        nameEnglish: 'Sunrise',
        formattedTime: '06:00',
        minuteOfDay: 360,
      ),
      const SakeenahPrayerMoment(
        id: 'DHUHR',
        nameArabic: 'الظهر',
        nameEnglish: 'Dhuhr',
        formattedTime: '12:00',
        minuteOfDay: 720,
      ),
      const SakeenahPrayerMoment(
        id: 'ASR',
        nameArabic: 'العصر',
        nameEnglish: 'Asr',
        formattedTime: '15:00',
        minuteOfDay: 900,
      ),
      const SakeenahPrayerMoment(
        id: 'MAGHRIB',
        nameArabic: 'المغرب',
        nameEnglish: 'Maghrib',
        formattedTime: '18:00',
        minuteOfDay: 1080,
      ),
      const SakeenahPrayerMoment(
        id: 'ISHA',
        nameArabic: 'العشاء',
        nameEnglish: 'Isha',
        formattedTime: '19:00',
        minuteOfDay: 1140,
      ),
    ];
    final snapshot = NowDaySnapshot(
      prayers: prayers,
      currentLocalMinutes: 990,
      utcOffsetMinutes: 0,
      cityName: 'إسطنبول',
      locationIsExplicit: true,
      hijriDate: null,
      pagesReadToday: 0,
      lastReadSurah: null,
      lastReadAyah: null,
    );
    final now = DateTime.utc(2027, 2, 8, 16, 30);

    await tester.pumpWidget(
      MaterialApp(
        home: RamadanTodayScreen(
          ramadanStartDate: DateTime.utc(2027, 2, 8),
          palette: SakeenahV4Palette.light,
          isArabic: true,
          clock: () => now,
          loadPrayerSnapshot: () async => snapshot,
          onOpenPrayer: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    expect(find.text('اليوم ١ من رمضان'), findsOneWidget);
    expect(find.text('حتى الإفطار'), findsOneWidget);
    expect(find.text('المغرب'), findsOneWidget);
    expect(find.text('٠١ : ٣٠ : ٠٠'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ورد القرآن'),
      240,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('ورد القرآن'), findsOneWidget);
    expect(find.text('التراويح'), findsOneWidget);
    expect(find.text('الصدقة'), findsOneWidget);
    expect(find.text('أذكار المساء'), findsOneWidget);
  });
}

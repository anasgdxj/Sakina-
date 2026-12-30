import 'package:timezone/timezone.dart' as tz;

import '../../core/bridge/android_native_bridge.dart';
import '../../data/quran_reader_store.dart';
import '../worship/prayer/data/prayer_calculation_service.dart';
import '../worship/prayer/data/prayer_models.dart';
import '../worship/prayer/data/prayer_preferences_store.dart';

class SakeenahPrayerMoment {
  final String id;
  final String nameArabic;
  final String nameEnglish;
  final String formattedTime;
  final int minuteOfDay;

  const SakeenahPrayerMoment({
    required this.id,
    required this.nameArabic,
    required this.nameEnglish,
    required this.formattedTime,
    required this.minuteOfDay,
  });
}

class NowDaySnapshot {
  final List<SakeenahPrayerMoment> prayers;
  final int currentLocalMinutes;
  final int utcOffsetMinutes;
  final String cityName;
  final bool locationIsExplicit;
  final String? hijriDate;
  final int pagesReadToday;
  final int? lastReadSurah;
  final int? lastReadAyah;

  const NowDaySnapshot({
    required this.prayers,
    required this.currentLocalMinutes,
    required this.utcOffsetMinutes,
    required this.cityName,
    required this.locationIsExplicit,
    required this.hijriDate,
    required this.pagesReadToday,
    required this.lastReadSurah,
    required this.lastReadAyah,
  });

  List<SakeenahPrayerMoment> get obligatoryPrayers =>
      prayers.where((prayer) => prayer.id != 'SUNRISE').toList(growable: false);
}

class NowDayRepository {
  final PrayerPreferencesStore _preferencesStore;
  final PrayerCalculationService _calculationService;

  NowDayRepository({
    PrayerPreferencesStore? preferencesStore,
    PrayerCalculationService? calculationService,
  })  : _preferencesStore = preferencesStore ?? PrayerPreferencesStore(),
        _calculationService =
            calculationService ?? PrayerCalculationService();

  Future<NowDaySnapshot> load() async {
    final settings = await _preferencesStore.load();
    final schedule = await _calculationService.calculateForDate(settings);
    final localNow = tz.TZDateTime.now(schedule.timeZone);
    final currentLocalMinutes = localNow.hour * 60 + localNow.minute;

    final prayers = <PrayerMoment>[
      schedule.fajr,
      schedule.sunrise,
      schedule.dhuhr,
      schedule.asr,
      schedule.maghrib,
      schedule.isha,
    ];

    final moments = prayers.map((prayer) {
      return SakeenahPrayerMoment(
        id: prayer.id,
        nameArabic: prayer.nameArabic,
        nameEnglish: prayer.nameEnglish,
        formattedTime: _formatTime(prayer.time),
        minuteOfDay: prayer.minuteOfDay,
      );
    }).toList(growable: false);

    String? hijriDate;
    try {
      final snapshot = await AndroidNativeBridge.getHijriSnapshot();
      hijriDate = snapshot['formattedHijriArabic']?.toString();
    } catch (_) {
      hijriDate = null;
    }

    var pagesReadToday = 0;
    try {
      final logs = await AndroidNativeBridge.getHabitLogs();
      final dateKey = _dateKey(localNow);
      Map<String, dynamic>? today;
      for (final log in logs) {
        if (log['dateKey'] == dateKey) {
          today = log;
          break;
        }
      }
      final pages = today?['quranPagesRead'];
      pagesReadToday = pages is num ? pages.toInt().clamp(0, 604) : 0;
    } catch (_) {
      pagesReadToday = 0;
    }

    Map<String, int>? lastRead;
    try {
      lastRead = await QuranReaderStore.loadLastRead();
    } catch (_) {
      lastRead = null;
    }

    return NowDaySnapshot(
      prayers: List<SakeenahPrayerMoment>.unmodifiable(moments),
      currentLocalMinutes: currentLocalMinutes,
      utcOffsetMinutes: schedule.utcOffsetMinutes,
      cityName: settings.cityName,
      locationIsExplicit: settings.isConfigured,
      hijriDate: hijriDate,
      pagesReadToday: pagesReadToday,
      lastReadSurah: lastRead?['surah'],
      lastReadAyah: lastRead?['ayah'],
    );
  }

  String _dateKey(DateTime date) =>
      date.year.toString().padLeft(4, '0') +
      '-' +
      date.month.toString().padLeft(2, '0') +
      '-' +
      date.day.toString().padLeft(2, '0');

  String _formatTime(DateTime date) =>
      date.hour.toString().padLeft(2, '0') +
      ':' +
      date.minute.toString().padLeft(2, '0');
}

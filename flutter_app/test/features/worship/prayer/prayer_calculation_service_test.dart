import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_calculation_service.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_models.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_preferences_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('calculates five prayers and sunrise for Istanbul using an IANA timezone', () async {
    final settings = PrayerSettings.initial.copyWith(isConfigured: true);
    final service = PrayerCalculationService();
    final schedule = await service.calculateForDate(
      settings,
      date: DateTime(2027, 2, 8),
    );

    expect(schedule.prayers.map((prayer) => prayer.id).toList(), [
      'FAJR',
      'DHUHR',
      'ASR',
      'MAGHRIB',
      'ISHA',
    ]);
    expect(schedule.sunrise.id, 'SUNRISE');
    expect(schedule.timeZone.name, 'Europe/Istanbul');
    expect(schedule.fajr.time.isBefore(schedule.sunrise.time), isTrue);
    expect(schedule.sunrise.time.isBefore(schedule.dhuhr.time), isTrue);
    expect(schedule.dhuhr.time.isBefore(schedule.asr.time), isTrue);
    expect(schedule.asr.time.isBefore(schedule.maghrib.time), isTrue);
    expect(schedule.maghrib.time.isBefore(schedule.isha.time), isTrue);
  });

  test('uses the selected city date when the phone and city are on different days', () async {
    final service = PrayerCalculationService(
      clock: () => DateTime.utc(2027, 2, 8, 22, 30),
    );
    final tokyo = PrayerSettings.initial.copyWith(
      cityName: 'Tokyo',
      latitude: 35.6762,
      longitude: 139.6503,
      timeZoneId: 'Asia/Tokyo',
      isConfigured: true,
    );

    final schedule = await service.calculateForDate(tokyo);

    expect(schedule.timeZone.name, 'Asia/Tokyo');
    expect(schedule.date.year, 2027);
    expect(schedule.date.month, 2);
    expect(schedule.date.day, 9);
  });

  test('Imsak is ten minutes before Fajr and Iftar is Maghrib', () async {
    final service = PrayerCalculationService();
    final schedule = await service.calculateForDate(
      PrayerSettings.initial,
      date: DateTime(2027, 2, 8),
    );

    expect(schedule.fajr.time.difference(schedule.imsak), const Duration(minutes: 10));
    expect(schedule.iftar, schedule.maghrib.time);
  });

  test('next prayer is always a future event in the selected timezone', () async {
    final service = PrayerCalculationService();
    final now = DateTime.utc(2027, 2, 8, 9, 0);
    final event = await service.nextPrayer(
      PrayerSettings.initial,
      now: now,
    );

    expect(event.time.isAfter(now), isTrue);
    expect(event.remaining.isNegative, isFalse);
  });

  test('maps all requested calculation methods to their named IDs', () {
    expect(PrayerCalculationMethod.fromId('UMM_AL_QURA'), PrayerCalculationMethod.ummAlQura);
    expect(PrayerCalculationMethod.fromId('MWL'), PrayerCalculationMethod.muslimWorldLeague);
    expect(PrayerCalculationMethod.fromId('EGYPT'), PrayerCalculationMethod.egyptian);
    expect(PrayerCalculationMethod.fromId('DIYANET'), PrayerCalculationMethod.turkiye);
    expect(PrayerCalculationMethod.fromId('KARACHI'), PrayerCalculationMethod.karachi);
    expect(PrayerCalculationMethod.fromId('ISNA'), PrayerCalculationMethod.isna);
  });

  test('persists chosen city, timezone, method, madhab, and reminder interval', () async {
    final store = PrayerPreferencesStore();
    final city = PrayerCityPreset.byId('cairo')!;
    final settings = PrayerSettings.initial.copyWith(
      cityName: city.nameArabic,
      latitude: city.latitude,
      longitude: city.longitude,
      timeZoneId: city.timeZoneId,
      calculationMethod: PrayerCalculationMethod.egyptian,
      madhab: PrayerMadhab.shafi,
      isConfigured: true,
      remindersEnabled: true,
      reminderMinutesBefore: 15,
    );

    await store.save(settings);
    final loaded = await store.load();

    expect(loaded.cityName, 'القاهرة');
    expect(loaded.latitude, 30.0444);
    expect(loaded.longitude, 31.2357);
    expect(loaded.timeZoneId, 'Africa/Cairo');
    expect(loaded.calculationMethod, PrayerCalculationMethod.egyptian);
    expect(loaded.madhab, PrayerMadhab.shafi);
    expect(loaded.isConfigured, isTrue);
    expect(loaded.remindersEnabled, isTrue);
    expect(loaded.reminderMinutesBefore, 15);
  });

  test('defaults to Istanbul without silently treating it as an approved device location', () async {
    final loaded = await PrayerPreferencesStore().load();

    expect(loaded.cityName, 'إسطنبول');
    expect(loaded.timeZoneId, 'Europe/Istanbul');
    expect(loaded.isConfigured, isFalse);
    expect(loaded.usesDeviceLocation, isFalse);
    expect(loaded.remindersEnabled, isFalse);
  });

  test('rejects invalid coordinates and unsupported notification lead times', () async {
    final store = PrayerPreferencesStore();
    await expectLater(
      store.save(PrayerSettings.initial.copyWith(latitude: 95)),
      throwsFormatException,
    );
    await expectLater(
      store.save(PrayerSettings.initial.copyWith(reminderMinutesBefore: 7)),
      throwsFormatException,
    );
  });
}

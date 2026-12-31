import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/services/prayer_times_service.dart';

void main() {
  group('PrayerTimesService', () {
    test('calculates a complete ordered daily schedule for Istanbul', () {
      final schedule = PrayerTimesService.calculate(
        latitude: 41.0082,
        longitude: 28.9784,
        date: DateTime(2026, 12, 16, 12),
        methodId: 'DIYANET',
      );

      expect(schedule.map((slot) => slot.id).toList(), [
        'FAJR',
        'SUNRISE',
        'DHUHR',
        'ASR',
        'MAGHRIB',
        'ISHA',
      ]);

      for (var index = 1; index < schedule.length; index++) {
        expect(
          schedule[index].minutesOfDay,
          greaterThan(schedule[index - 1].minutesOfDay),
        );
      }
    });

    test('uses the selected calculation method for Fajr and Isha', () {
      final date = DateTime(2026, 6, 16, 12);
      final diyanet = PrayerTimesService.calculate(
        latitude: 41.0082,
        longitude: 28.9784,
        date: date,
        methodId: 'DIYANET',
      );
      final isna = PrayerTimesService.calculate(
        latitude: 41.0082,
        longitude: 28.9784,
        date: date,
        methodId: 'ISNA',
      );

      expect(diyanet.first.minutesOfDay, isNot(isna.first.minutesOfDay));
      expect(diyanet.last.minutesOfDay, isNot(isna.last.minutesOfDay));
    });

    test('calculates a different schedule for a different city', () {
      final date = DateTime(2026, 12, 16, 12);
      final makkah = PrayerTimesService.calculate(
        latitude: 21.4225,
        longitude: 39.8262,
        date: date,
        methodId: 'UMM_AL_QURA',
      );
      final istanbul = PrayerTimesService.calculate(
        latitude: 41.0082,
        longitude: 28.9784,
        date: date,
        methodId: 'DIYANET',
      );

      expect(makkah[2].minutesOfDay, isNot(istanbul[2].minutesOfDay));
      expect(makkah[0].minutesOfDay, isNot(istanbul[0].minutesOfDay));
    });

    test('rolls the next prayer to tomorrow Fajr after Isha', () {
      final schedule = PrayerTimesService.calculate(
        latitude: 41.0082,
        longitude: 28.9784,
        date: DateTime(2026, 12, 16, 12),
        methodId: 'DIYANET',
      );
      final afterIsha = DateTime(
        2026,
        12,
        16,
        23,
        30,
      );

      final next = PrayerTimesService.nextPrayerForNow(schedule, afterIsha);
      final remaining = PrayerTimesService.minutesUntilNextPrayer(schedule, afterIsha);

      expect(next.id, 'FAJR');
      expect(remaining, greaterThan(0));
      expect(remaining, lessThan(1440));
    });

    test('keeps prayer progress within the dial range', () {
      final schedule = PrayerTimesService.calculate(
        latitude: 41.0082,
        longitude: 28.9784,
        date: DateTime(2026, 12, 16, 12),
        methodId: 'DIYANET',
      );
      final progress = PrayerTimesService.progressBetweenPrayers(
        schedule,
        DateTime(2026, 12, 16, 12, 30),
      );

      expect(progress, inInclusiveRange(0.0, 1.0));
    });

    test('rejects invalid coordinates', () {
      expect(
        () => PrayerTimesService.calculate(
          latitude: 95,
          longitude: 28,
          date: DateTime(2026, 12, 16),
        ),
        throwsArgumentError,
      );
      expect(
        () => PrayerTimesService.calculate(
          latitude: 41,
          longitude: 181,
          date: DateTime(2026, 12, 16),
        ),
        throwsArgumentError,
      );
    });

    test('converts minutes using a 24-hour clock', () {
      expect(PrayerTimesService.formatMinutes(0), '00:00');
      expect(PrayerTimesService.formatMinutes(754), '12:34');
      expect(PrayerTimesService.formatMinutes(1500), '01:00');
    });
  });
}

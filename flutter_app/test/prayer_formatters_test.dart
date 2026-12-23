import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/utils/prayer_formatters.dart';

void main() {
  group('minutesUntilNextPrayer', () {
    test('computes same-day delta', () {
      expect(minutesUntilNextPrayer(300, 450), 150);
      expect(minutesUntilNextPrayer(600, 600), 0);
    });

    test('wraps across midnight', () {
      expect(minutesUntilNextPrayer(1400, 300), 340);
      expect(minutesUntilNextPrayer(1439, 0), 1);
    });

    test('handles out-of-range inputs safely', () {
      expect(minutesUntilNextPrayer(-60, 60), 120);
      expect(minutesUntilNextPrayer(1500, 120), 60);
    });
  });

  group('formatPrayerCountdown', () {
    test('formats Arabic countdown with Western digits', () {
      expect(formatPrayerCountdown(135, isArabic: true), '02 س  15 د');
      expect(formatPrayerCountdown(5, isArabic: true), '00 س  05 د');
    });

    test('formats English countdown with Western digits', () {
      expect(formatPrayerCountdown(135, isArabic: false), '02 h  15 m');
      expect(formatPrayerCountdown(0, isArabic: false), '00 h  00 m');
    });

    test('clamps negative durations to zero', () {
      expect(formatPrayerCountdown(-45, isArabic: true), '00 س  00 د');
      expect(formatPrayerCountdown(-45, isArabic: false), '00 h  00 m');
    });
  });

  group('normalizeCompassBearing', () {
    test('normalizes positive, negative, and multi-turn angles', () {
      expect(normalizeCompassBearing(0), 0.0);
      expect(normalizeCompassBearing(360), 0.0);
      expect(normalizeCompassBearing(-90), 270.0);
      expect(normalizeCompassBearing(496.5), 136.5);
    });

    test('returns null for NaN and infinity', () {
      expect(normalizeCompassBearing(double.nan), isNull);
      expect(normalizeCompassBearing(double.infinity), isNull);
      expect(normalizeCompassBearing(double.negativeInfinity), isNull);
    });
  });

  group('formatQiblaBearing', () {
    test('formats Arabic and English 8-point cardinal labels', () {
      expect(formatQiblaBearing(0, isArabic: true), '0° · شمال');
      expect(formatQiblaBearing(136.2, isArabic: true), '136° · جنوب شرق');
      expect(formatQiblaBearing(136.2, isArabic: false), '136° · SE');
      expect(formatQiblaBearing(270, isArabic: false), '270° · W');
      expect(formatQiblaBearing(359.7, isArabic: false), '0° · N');
    });

    test('returns null for invalid angles', () {
      expect(formatQiblaBearing(double.nan, isArabic: true), isNull);
      expect(formatQiblaBearing(double.infinity, isArabic: false), isNull);
    });
  });
}

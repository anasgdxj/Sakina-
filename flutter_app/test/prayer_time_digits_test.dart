import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/utils/prayer_time_digits.dart';

void main() {
  group('normalizePrayerTimeDigits', () {
    test('converts Arabic-Indic digits while preserving Arabic text', () {
      expect(normalizePrayerTimeDigits('٠٥:٣٠ ص'), '05:30 ص');
    });

    test('converts Persian digits', () {
      expect(normalizePrayerTimeDigits('۰۵:۳۰'), '05:30');
    });

    test('leaves Western digits and punctuation unchanged', () {
      expect(normalizePrayerTimeDigits('17:45'), '17:45');
    });

    test('normalizes mixed digit sets consistently', () {
      expect(normalizePrayerTimeDigits('٠٥:۳۰ AM'), '05:30 AM');
    });
  });
}

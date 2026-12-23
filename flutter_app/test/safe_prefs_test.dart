import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/utils/safe_prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('safe_prefs helpers', () {
    test('return safe defaults when prefs instance is null', () {
      expect(readStoredDouble(null, 'lat'), isNull);
      expect(readStoredInt(null, 'count'), isNull);
      expect(readStoredString(null, 'city'), isNull);
      expect(readStoredBool(null, 'flag'), isFalse);
      expect(readStoredBool(null, 'flag', defaultValue: true), isTrue);
    });

    test('readStoredDouble parses double, int, and numeric strings', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'd': 21.4225,
        'i': 39,
        's': ' 41.0082 ',
        'bad': 'not-a-number',
        'nan': double.nan,
        'inf': double.infinity,
      });
      final prefs = await SharedPreferences.getInstance();

      expect(readStoredDouble(prefs, 'd'), 21.4225);
      expect(readStoredDouble(prefs, 'i'), 39.0);
      expect(readStoredDouble(prefs, 's'), 41.0082);
      expect(readStoredDouble(prefs, 'bad'), isNull);
      expect(readStoredDouble(prefs, 'nan'), isNull);
      expect(readStoredDouble(prefs, 'inf'), isNull);
      expect(readStoredDouble(prefs, 'missing'), isNull);
    });

    test('readStoredInt parses int, double, and integer strings', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'i': 42,
        'd': 7.0,
        's': ' 12 ',
        'sd': '15.0',
        'frac': '15.5',
        'bad': 'abc',
      });
      final prefs = await SharedPreferences.getInstance();

      expect(readStoredInt(prefs, 'i'), 42);
      expect(readStoredInt(prefs, 'd'), 7);
      expect(readStoredInt(prefs, 's'), 12);
      expect(readStoredInt(prefs, 'sd'), 15);
      expect(readStoredInt(prefs, 'frac'), isNull);
      expect(readStoredInt(prefs, 'bad'), isNull);
    });

    test('readStoredString trims non-empty strings and rejects blank/non-strings', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'city': '  إسطنبول  ',
        'blank': '   ',
        'num': 123,
      });
      final prefs = await SharedPreferences.getInstance();

      expect(readStoredString(prefs, 'city'), 'إسطنبول');
      expect(readStoredString(prefs, 'blank'), isNull);
      expect(readStoredString(prefs, 'num'), isNull);
      expect(readStoredString(prefs, 'missing'), isNull);
    });

    test('readStoredBool handles bool, int 1/0, and string variants', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'bt': true,
        'bf': false,
        'it': 1,
        'if': 0,
        'ibad': 2,
        'st': ' TRUE ',
        'sf': 'false',
        's1': '1',
        's0': '0',
        'sbad': 'maybe',
      });
      final prefs = await SharedPreferences.getInstance();

      expect(readStoredBool(prefs, 'bt'), isTrue);
      expect(readStoredBool(prefs, 'bf'), isFalse);
      expect(readStoredBool(prefs, 'it'), isTrue);
      expect(readStoredBool(prefs, 'if'), isFalse);
      expect(readStoredBool(prefs, 'ibad'), isFalse);
      expect(readStoredBool(prefs, 'ibad', defaultValue: true), isTrue);
      expect(readStoredBool(prefs, 'st'), isTrue);
      expect(readStoredBool(prefs, 'sf'), isFalse);
      expect(readStoredBool(prefs, 's1'), isTrue);
      expect(readStoredBool(prefs, 's0'), isFalse);
      expect(readStoredBool(prefs, 'sbad'), isFalse);
    });

    test('isValidCoordinatePair validates finite geographic bounds', () {
      expect(isValidCoordinatePair(21.4225, 39.8262), isTrue);
      expect(isValidCoordinatePair(-90, -180), isTrue);
      expect(isValidCoordinatePair(90, 180), isTrue);
      expect(isValidCoordinatePair(90.1, 0), isFalse);
      expect(isValidCoordinatePair(0, -180.1), isFalse);
      expect(isValidCoordinatePair(double.nan, 39.8), isFalse);
      expect(isValidCoordinatePair(21.4, double.infinity), isFalse);
      expect(isValidCoordinatePair(null, 39.8), isFalse);
    });
  });
}

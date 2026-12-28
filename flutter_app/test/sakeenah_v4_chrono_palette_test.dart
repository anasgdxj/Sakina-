import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';

double _contrastRatio(Color foreground, Color background) {
  final first = foreground.computeLuminance();
  final second = background.computeLuminance();
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Sakeenah V4 chrono palette', () {
    test('changes the warm and mineral accents across the four daily phases', () {
      final dawn = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 7),
      );
      final daylight = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 13),
      );
      final dusk = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 17),
      );
      final night = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 22),
      );

      expect(dawn.copper, isNot(daylight.copper));
      expect(daylight.copper, isNot(dusk.copper));
      expect(dusk.copper, isNot(night.copper));
      expect(dawn.mineralSoft, isNot(night.mineralSoft));
      expect(dawn.canvas, isNot(dusk.canvas));
    });

    test('foreground accents meet WCAG AA contrast in every daily phase', () {
      const hours = [7, 13, 17, 22];
      for (final mode in [
        SakeenahThemeMode.clayLight,
        SakeenahThemeMode.obsidianNight,
      ]) {
        for (final hour in hours) {
          final palette = SakeenahV4Palette.fromChrono(
            mode: mode,
            now: DateTime(2026, 12, 28, hour),
          );
          expect(_contrastRatio(palette.copper, palette.canvas),
              greaterThanOrEqualTo(4.5));
          expect(_contrastRatio(palette.mineral, palette.canvas),
              greaterThanOrEqualTo(4.5));
        }
      }
    });

    test('manual dark mode uses a true OLED-black canvas in every daily phase', () {
      const hours = [7, 13, 17, 22];
      for (final hour in hours) {
        final palette = SakeenahV4Palette.fromChrono(
          mode: SakeenahThemeMode.obsidianNight,
          now: DateTime(2026, 12, 28, hour),
        );
        expect(palette.isDark, isTrue);
        expect(palette.canvas, const Color(0xFF000000));
        expect(_contrastRatio(palette.ink, palette.canvas),
            greaterThanOrEqualTo(7.0));
      }
    });

    test('system mode follows the night phase while manual modes remain fixed', () {
      final systemDawn = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.system,
        now: DateTime(2026, 12, 28, 7),
      );
      final systemNight = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.system,
        now: DateTime(2026, 12, 28, 22),
      );
      final forcedLightNight = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 22),
      );
      final forcedDarkDay = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.obsidianNight,
        now: DateTime(2026, 12, 28, 13),
      );

      expect(systemDawn.isDark, isFalse);
      expect(systemNight.isDark, isTrue);
      expect(forcedLightNight.isDark, isFalse);
      expect(forcedDarkDay.isDark, isTrue);
    });
  });
}

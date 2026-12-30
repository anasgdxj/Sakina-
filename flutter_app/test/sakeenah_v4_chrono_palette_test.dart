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
  group('Sakeenah appearance palettes', () {
    test('light, dark and glass palettes are distinct and stable', () {
      final lightMorning = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 7),
      );
      final lightNight = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 22),
      );
      final dark = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.obsidianNight,
        now: DateTime(2026, 12, 28, 13),
      );
      final glass = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.glass,
        now: DateTime(2026, 12, 28, 13),
      );

      expect(lightMorning.canvas, lightNight.canvas);
      expect(lightMorning.isDark, isFalse);
      expect(dark.isDark, isTrue);
      expect(glass.isDark, isFalse);
      expect(lightMorning.canvas, isNot(dark.canvas));
      expect(dark.canvas, isNot(glass.canvas));
      expect(lightMorning.canvas, isNot(glass.canvas));
      expect(dark.canvas, isNot(const Color(0xFF000000)));
    });

    test('all three palettes keep primary text comfortably readable', () {
      for (final mode in [
        SakeenahThemeMode.clayLight,
        SakeenahThemeMode.obsidianNight,
        SakeenahThemeMode.glass,
      ]) {
        final palette = SakeenahV4Palette.fromChrono(
          mode: mode,
          now: DateTime(2026, 12, 28, 14),
        );
        expect(
          _contrastRatio(palette.ink, palette.canvas),
          greaterThanOrEqualTo(7.0),
        );
      }
    });

    test('material style ids restore glass and flat independently', () {
      expect(SakeenahMaterialStyle.fromId('glass'), SakeenahMaterialStyle.glass);
      expect(SakeenahMaterialStyle.fromId('flat'), SakeenahMaterialStyle.flat);
      expect(SakeenahMaterialStyle.fromId(null), SakeenahMaterialStyle.glass);
    });

    test('legacy system id maps to the glass palette', () {
      expect(SakeenahThemeMode.fromId('clay_light'), SakeenahThemeMode.clayLight);
      expect(SakeenahThemeMode.fromId('obsidian_night'), SakeenahThemeMode.obsidianNight);
      expect(SakeenahThemeMode.fromId('glass'), SakeenahThemeMode.glass);
      expect(SakeenahThemeMode.fromId('system'), SakeenahThemeMode.glass);
    });
  });
}

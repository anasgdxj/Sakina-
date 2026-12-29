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
    test('paper and charcoal stay fixed while automatic sage follows local time', () {
      final paperMorning = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 7),
      );
      final paperNight = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.clayLight,
        now: DateTime(2026, 12, 28, 22),
      );
      final charcoal = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.obsidianNight,
        now: DateTime(2026, 12, 28, 13),
      );
      final sageDay = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.system,
        now: DateTime(2026, 12, 28, 13),
      );
      final sageNight = SakeenahV4Palette.fromChrono(
        mode: SakeenahThemeMode.system,
        now: DateTime(2026, 12, 28, 22),
      );

      expect(paperMorning.canvas, paperNight.canvas);
      expect(paperMorning.isDark, isFalse);
      expect(charcoal.isDark, isTrue);
      expect(sageDay.isDark, isFalse);
      expect(sageNight.isDark, isTrue);
      expect(sageDay.canvas, paperMorning.canvas);
      expect(paperMorning.canvas, isNot(charcoal.canvas));
      expect(charcoal.canvas, isNot(sageNight.canvas));
      expect(charcoal.canvas, isNot(const Color(0xFF000000)));
      expect(sageNight.canvas, isNot(const Color(0xFF000000)));
      expect(charcoal.canvas, const Color(0xFF211D1A));
      expect(sageNight.canvas, const Color(0xFF1D302C));
    });

    test('all three palettes keep primary text comfortably readable', () {
      for (final mode in [
        SakeenahThemeMode.clayLight,
        SakeenahThemeMode.obsidianNight,
        SakeenahThemeMode.system,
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

    test('legacy theme ids migrate to the closest new palette', () {
      expect(SakeenahThemeMode.fromId('clay_light'), SakeenahThemeMode.clayLight);
      expect(SakeenahThemeMode.fromId('obsidian_night'), SakeenahThemeMode.obsidianNight);
      expect(SakeenahThemeMode.fromId('system'), SakeenahThemeMode.system);
    });
  });
}

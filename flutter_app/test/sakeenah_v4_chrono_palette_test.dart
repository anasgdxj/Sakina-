import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';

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

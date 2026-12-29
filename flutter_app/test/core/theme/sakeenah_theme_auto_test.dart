import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';

void main() {
  group('Sakeenah automatic theme', () {
    test('follows daylight and night phases without overriding fixed themes', () {
      final beforeDawn = DateTime(2026, 12, 29, 4, 59);
      final dawn = DateTime(2026, 12, 29, 5);
      final noon = DateTime(2026, 12, 29, 12);
      final dusk = DateTime(2026, 12, 29, 18, 59);
      final night = DateTime(2026, 12, 29, 19);

      SakeenahSanctuaryPalette resolve(SakeenahThemeMode mode, DateTime now) =>
          SakeenahSanctuaryPalette.resolve(
            mode: mode,
            platformBrightness: Brightness.light,
            now: now,
          );

      expect(resolve(SakeenahThemeMode.system, beforeDawn).isDark, isTrue);
      expect(resolve(SakeenahThemeMode.system, dawn).isDark, isFalse);
      expect(resolve(SakeenahThemeMode.system, noon).isDark, isFalse);
      expect(resolve(SakeenahThemeMode.system, dusk).isDark, isFalse);
      expect(resolve(SakeenahThemeMode.system, night).isDark, isTrue);

      expect(resolve(SakeenahThemeMode.clayLight, night).isDark, isFalse);
      expect(resolve(SakeenahThemeMode.obsidianNight, noon).isDark, isTrue);
    });


    test('MaterialApp theme follows the same automatic local-time phases', () {
      expect(
        resolveMaterialThemeMode(
          SakeenahThemeMode.system,
          now: DateTime(2026, 12, 29, 12),
        ),
        ThemeMode.light,
      );
      expect(
        resolveMaterialThemeMode(
          SakeenahThemeMode.system,
          now: DateTime(2026, 12, 29, 22),
        ),
        ThemeMode.dark,
      );
      expect(
        resolveMaterialThemeMode(
          SakeenahThemeMode.clayLight,
          now: DateTime(2026, 12, 29, 22),
        ),
        ThemeMode.light,
      );
      expect(
        resolveMaterialThemeMode(
          SakeenahThemeMode.obsidianNight,
          now: DateTime(2026, 12, 29, 12),
        ),
        ThemeMode.dark,
      );
    });

    test('changes the selected chrono phase through the day', () {
      expect(
        SakeenahChronoColors.phaseAt(DateTime(2026, 12, 29, 7)),
        SakeenahChronoPhase.dawn,
      );
      expect(
        SakeenahChronoColors.phaseAt(DateTime(2026, 12, 29, 13)),
        SakeenahChronoPhase.daylight,
      );
      expect(
        SakeenahChronoColors.phaseAt(DateTime(2026, 12, 29, 17)),
        SakeenahChronoPhase.dusk,
      );
      expect(
        SakeenahChronoColors.phaseAt(DateTime(2026, 12, 29, 23)),
        SakeenahChronoPhase.night,
      );
    });
  });
}

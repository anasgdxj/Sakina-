import 'package:flutter/material.dart';

enum SakeenahThemeMode {
  clayLight('paper'),
  obsidianNight('charcoal'),
  system('sage');

  final String id;
  const SakeenahThemeMode(this.id);

  static SakeenahThemeMode fromId(String? id) {
    return switch (id) {
      'charcoal' || 'obsidian_night' || 'charcoal_night' => SakeenahThemeMode.obsidianNight,
      'paper' || 'clay_light' => SakeenahThemeMode.clayLight,
      'sage' || 'system' => SakeenahThemeMode.system,
      _ => SakeenahThemeMode.clayLight,
    };
  }
}

enum SakeenahMaterialStyle {
  glass('glass'),
  flat('flat');

  final String id;
  const SakeenahMaterialStyle(this.id);

  static SakeenahMaterialStyle fromId(String? id) =>
      id == 'flat' ? SakeenahMaterialStyle.flat : SakeenahMaterialStyle.glass;
}

enum SakeenahChronoPhase { dawn, daylight, dusk, night }

ThemeMode resolveMaterialThemeMode(
  SakeenahThemeMode mode, {
  DateTime? now,
}) {
  return switch (mode) {
    SakeenahThemeMode.clayLight => ThemeMode.light,
    SakeenahThemeMode.obsidianNight => ThemeMode.dark,
    SakeenahThemeMode.system =>
      SakeenahChronoColors.phaseAt(now ?? DateTime.now()) ==
              SakeenahChronoPhase.night
          ? ThemeMode.dark
          : ThemeMode.light,
  };
}

class SakeenahChronoColors {
  const SakeenahChronoColors._();

  static SakeenahChronoPhase phaseAt(DateTime moment) {
    final hour = moment.hour;
    if (hour >= 5 && hour < 10) return SakeenahChronoPhase.dawn;
    if (hour >= 10 && hour < 16) return SakeenahChronoPhase.daylight;
    if (hour >= 16 && hour < 19) return SakeenahChronoPhase.dusk;
    return SakeenahChronoPhase.night;
  }

  static String arabicLabel(SakeenahChronoPhase phase) {
    return switch (phase) {
      SakeenahChronoPhase.dawn => 'ضياء الصباح',
      SakeenahChronoPhase.daylight => 'نور الضحى',
      SakeenahChronoPhase.dusk => 'وهج الغروب',
      SakeenahChronoPhase.night => 'سكون الليل',
    };
  }
}

@immutable
class SakeenahSanctuaryPalette {
  final bool isDark;
  final SakeenahChronoPhase period;
  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color hairline;
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;
  final Color terracotta;
  final Color carmine;
  final Color celestial;
  final Color celestialSoft;
  final Color terracottaSoft;
  final Color dockBackground;
  final Color glowCenter;
  final Color gradientTop;
  final Color gradientBottom;
  final Color arcTrack;

  const SakeenahSanctuaryPalette({
    required this.isDark,
    required this.period,
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.hairline,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.terracotta,
    required this.carmine,
    required this.celestial,
    required this.celestialSoft,
    required this.terracottaSoft,
    required this.dockBackground,
    required this.glowCenter,
    required this.gradientTop,
    required this.gradientBottom,
    required this.arcTrack,
  });

  static SakeenahSanctuaryPalette resolve({
    required SakeenahThemeMode mode,
    required Brightness platformBrightness,
    DateTime? now,
  }) {
    final moment = now ?? DateTime.now();
    final period = SakeenahChronoColors.phaseAt(moment);
    final isDark = switch (mode) {
      SakeenahThemeMode.clayLight => false,
      SakeenahThemeMode.obsidianNight => true,
      SakeenahThemeMode.system => period == SakeenahChronoPhase.night,
    };

    final accent = switch (period) {
      SakeenahChronoPhase.dawn => const Color(0xFF927B62),
      SakeenahChronoPhase.daylight => const Color(0xFF9B7953),
      SakeenahChronoPhase.dusk => const Color(0xFFB87958),
      SakeenahChronoPhase.night => const Color(0xFFAFC1E0),
    };
    final warmAccent = switch (period) {
      SakeenahChronoPhase.dawn => const Color(0xFFC59B6D),
      SakeenahChronoPhase.daylight => const Color(0xFFB78D60),
      SakeenahChronoPhase.dusk => const Color(0xFFD49A70),
      SakeenahChronoPhase.night => const Color(0xFFD6B27F),
    };

    if (isDark) {
      // Warm charcoal and botanical sage avoid absolute black.
      final nightCanvas = mode == SakeenahThemeMode.system
          ? const Color(0xFF1D302C)
          : const Color(0xFF211D1A);
      final nightSurface = mode == SakeenahThemeMode.system
          ? const Color(0xFF294039)
          : const Color(0xFF302822);
      return SakeenahSanctuaryPalette(
        isDark: true,
        period: period,
        canvas: nightCanvas,
        surface: nightSurface,
        surfaceMuted: nightSurface.withValues(alpha: 0.72),
        hairline: (mode == SakeenahThemeMode.system ? const Color(0xFF536A5E) : const Color(0xFF59483A)).withValues(alpha: 0.62),
        ink: const Color(0xFFF4F1E9),
        inkMuted: mode == SakeenahThemeMode.system ? const Color(0xFFC0C8B9) : const Color(0xFFC8BDAF),
        inkSubtle: mode == SakeenahThemeMode.system ? const Color(0xFF91A092) : const Color(0xFF9E8D7B),
        terracotta: const Color(0xFFC6A46A),
        carmine: const Color(0xFFC6A46A),
        celestial: const Color(0xFFE2D7C4),
        celestialSoft: const Color(0xFFC6A46A).withValues(alpha: 0.15),
        terracottaSoft: const Color(0xFFC6A46A).withValues(alpha: 0.14),
        dockBackground: nightSurface.withValues(alpha: 0.94),
        glowCenter: const Color(0xFFC6A46A).withValues(alpha: 0.13),
        gradientTop: nightCanvas,
        gradientBottom: mode == SakeenahThemeMode.system ? const Color(0xFF192A26) : const Color(0xFF171411),
        arcTrack: const Color(0xFF485563).withValues(alpha: 0.48),
      );
    }

    const lightCanvas = Color(0xFFF2EBDD);
    const lightSurface = Color(0xFFFAF6EC);
    return SakeenahSanctuaryPalette(
      isDark: false,
      period: period,
      canvas: lightCanvas,
      surface: lightSurface,
      surfaceMuted: const Color(0xFFEAE3D8),
      hairline: const Color(0xFFC5B8A7).withValues(alpha: 0.34),
      ink: const Color(0xFF30271F),
      inkMuted: const Color(0xFF716252),
      inkSubtle: const Color(0xFF988875),
      terracotta: const Color(0xFF9A7446),
      carmine: const Color(0xFF9A7446),
      celestial: const Color(0xFF65513A),
      celestialSoft: accent.withValues(alpha: 0.13),
      terracottaSoft: warmAccent.withValues(alpha: 0.14),
      dockBackground: lightSurface.withValues(alpha: 0.94),
      glowCenter: warmAccent.withValues(alpha: 0.14),
      gradientTop: lightCanvas,
      gradientBottom: lightSurface,
      arcTrack: const Color(0xFFC2B6A6).withValues(alpha: 0.56),
    );
  }
}

/// Dark surfaces are used for selected chips in dark mode so their labels and
/// checkmarks remain legible. Light mode uses the deep slate accent instead.
// Keep selected chips on a dark surface in night mode; ivory labels/checkmarks
// then retain WCAG-friendly contrast instead of blending into a pale accent fill.
Color sanctuaryChipSelectedBackground(SakeenahSanctuaryPalette palette) =>
    palette.isDark ? palette.surface : palette.celestial;

/// Foreground paired with [sanctuaryChipSelectedBackground].
Color sanctuaryChipSelectedForeground(SakeenahSanctuaryPalette palette) =>
    palette.isDark ? palette.ink : Colors.white;

class SwissHairline extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final EdgeInsetsGeometry margin;

  const SwissHairline({
    super.key,
    required this.palette,
    this.margin = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      height: 0.65,
      width: double.infinity,
      color: palette.hairline,
    );
  }
}

class SwissSectionBar extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final String indexCode;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const SwissSectionBar({
    super.key,
    required this.palette,
    required this.indexCode,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              indexCode,
              style: TextStyle(
                color: palette.carmine,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: palette.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle!,
                      style: TextStyle(color: palette.inkMuted, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
        const SizedBox(height: 12),
        SwissHairline(palette: palette),
      ],
    );
  }
}

class SanctuaryCanvasBlock extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final Widget child;
  final VoidCallback? onTap;
  final bool elevated;
  final bool hasSwissCarmineRule;
  final EdgeInsetsGeometry padding;

  const SanctuaryCanvasBlock({
    super.key,
    required this.palette,
    required this.child,
    this.onTap,
    this.elevated = false,
    this.hasSwissCarmineRule = false,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(20);
    return Material(
      color: elevated
          ? palette.surface.withValues(alpha: 0.78)
          : palette.surfaceMuted.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: palette.hairline.withValues(alpha: 0.55), width: 0.55),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          decoration: hasSwissCarmineRule
              ? BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(color: palette.carmine, width: 1.5),
                  ),
                )
              : null,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class SanctuaryPill extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final String label;
  final IconData? icon;
  final bool accentCarmine;

  const SanctuaryPill({
    super.key,
    required this.palette,
    required this.label,
    this.icon,
    this.accentCarmine = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = accentCarmine ? palette.carmine : palette.terracotta;
    final background = accentCarmine
        ? palette.carmine.withValues(alpha: 0.12)
        : palette.terracottaSoft;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';

enum SakeenahThemeMode {
  clayLight('clay_light'),
  obsidianNight('obsidian_night'),
  system('system');

  final String id;
  const SakeenahThemeMode(this.id);

  static SakeenahThemeMode fromId(String? id) {
    return switch (id) {
      'obsidian_night' || 'charcoal_night' => SakeenahThemeMode.obsidianNight,
      'clay_light' => SakeenahThemeMode.clayLight,
      _ => SakeenahThemeMode.system,
    };
  }
}

enum SakeenahChronoPhase { dawn, daylight, dusk, night }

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
      SakeenahChronoPhase.dawn => const Color(0xFF7899A0),
      SakeenahChronoPhase.daylight => const Color(0xFF718D91),
      SakeenahChronoPhase.dusk => const Color(0xFFB87958),
      SakeenahChronoPhase.night => const Color(0xFFAFC1E0),
    };
    final warmAccent = switch (period) {
      SakeenahChronoPhase.dawn => const Color(0xFFD3A56F),
      SakeenahChronoPhase.daylight => const Color(0xFFC39B68),
      SakeenahChronoPhase.dusk => const Color(0xFFD49A70),
      SakeenahChronoPhase.night => const Color(0xFFD6B27F),
    };

    if (isDark) {
      final nightCanvas = switch (period) {
        SakeenahChronoPhase.dawn => const Color(0xFF101923),
        SakeenahChronoPhase.daylight => const Color(0xFF111A20),
        SakeenahChronoPhase.dusk => const Color(0xFF1B1718),
        SakeenahChronoPhase.night => const Color(0xFF0B1019),
      };
      final nightSurface = switch (period) {
        SakeenahChronoPhase.dawn => const Color(0xFF17232D),
        SakeenahChronoPhase.daylight => const Color(0xFF19242A),
        SakeenahChronoPhase.dusk => const Color(0xFF251E20),
        SakeenahChronoPhase.night => const Color(0xFF141C29),
      };
      return SakeenahSanctuaryPalette(
        isDark: true,
        period: period,
        canvas: nightCanvas,
        surface: nightSurface,
        surfaceMuted: nightSurface.withValues(alpha: 0.72),
        hairline: const Color(0xFF34404C).withValues(alpha: 0.62),
        ink: const Color(0xFFF4F1E9),
        inkMuted: const Color(0xFFB6C0C9),
        inkSubtle: const Color(0xFF83909C),
        terracotta: warmAccent,
        carmine: accent,
        celestial: const Color(0xFFD7E0EF),
        celestialSoft: accent.withValues(alpha: 0.15),
        terracottaSoft: warmAccent.withValues(alpha: 0.14),
        dockBackground: nightSurface.withValues(alpha: 0.94),
        glowCenter: warmAccent.withValues(alpha: 0.13),
        gradientTop: nightCanvas,
        gradientBottom: const Color(0xFF111821),
        arcTrack: const Color(0xFF485563).withValues(alpha: 0.48),
      );
    }

    final lightCanvas = switch (period) {
      SakeenahChronoPhase.dawn => const Color(0xFFF0F5F2),
      SakeenahChronoPhase.daylight => const Color(0xFFF4F5F0),
      SakeenahChronoPhase.dusk => const Color(0xFFF5EDE3),
      SakeenahChronoPhase.night => const Color(0xFFEEF0F3),
    };
    final lightSurface = switch (period) {
      SakeenahChronoPhase.dawn => const Color(0xFFFAFCF8),
      SakeenahChronoPhase.daylight => const Color(0xFFFCFCF8),
      SakeenahChronoPhase.dusk => const Color(0xFFFBF6EF),
      SakeenahChronoPhase.night => const Color(0xFFF8F9FB),
    };
    return SakeenahSanctuaryPalette(
      isDark: false,
      period: period,
      canvas: lightCanvas,
      surface: lightSurface,
      surfaceMuted: const Color(0xFFE8ECE7),
      hairline: const Color(0xFF9CAAA7).withValues(alpha: 0.34),
      ink: const Color(0xFF1B2427),
      inkMuted: const Color(0xFF59676A),
      inkSubtle: const Color(0xFF879392),
      terracotta: warmAccent,
      carmine: accent,
      celestial: const Color(0xFF344E57),
      celestialSoft: accent.withValues(alpha: 0.13),
      terracottaSoft: warmAccent.withValues(alpha: 0.14),
      dockBackground: lightSurface.withValues(alpha: 0.94),
      glowCenter: warmAccent.withValues(alpha: 0.14),
      gradientTop: lightCanvas,
      gradientBottom: lightSurface,
      arcTrack: const Color(0xFFAFBCB7).withValues(alpha: 0.56),
    );
  }
}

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

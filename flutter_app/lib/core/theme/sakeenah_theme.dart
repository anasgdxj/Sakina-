import 'package:material_ui/material_ui.dart';

/// الهوية البصرية المدمجة: «المرصد السويسري الطيني» (Chrono-Swiss Clay Sanctuary)
/// تدمج:
/// 1. المرصد الفلكي والزمن السماوي (الأوبسيديان والبرونز الفلكي والقوس السماوي)
/// 2. الرواق الطيني المينيمالي (الحجر الجيري والتراكوتا والفضاءات المريحة دون صناديق مزدحمة)
/// 3. السِفْرُ السويسري الحريري (الفواصل الشعرية 0.7px، التباين الحبري، والأرقام الضخمة)
/// خالية تماماً من اللون الأخضر.
enum SakeenahThemeMode {
  clayLight('clay_light'),
  obsidianNight('obsidian_night'),
  system('system');

  final String id;
  const SakeenahThemeMode(this.id);

  static SakeenahThemeMode fromId(String? id) {
    return switch (id) {
      'obsidian_night' || 'charcoal_night' => SakeenahThemeMode.obsidianNight,
      'system' => SakeenahThemeMode.system,
      _ => SakeenahThemeMode.clayLight,
    };
  }
}

@immutable
class SakeenahSanctuaryPalette {
  final bool isDark;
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

  const SakeenahSanctuaryPalette({
    required this.isDark,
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
  });

  static SakeenahSanctuaryPalette resolve({
    required SakeenahThemeMode mode,
    required Brightness platformBrightness,
  }) {
    final useDark = switch (mode) {
      SakeenahThemeMode.clayLight => false,
      SakeenahThemeMode.obsidianNight => true,
      SakeenahThemeMode.system => platformBrightness == Brightness.dark,
    };

    if (useDark) {
      return const SakeenahSanctuaryPalette(
        isDark: true,
        canvas: Color(0xFF0A0D14),
        surface: Color(0xFF121824),
        surfaceMuted: Color(0xFF1A2232),
        hairline: Color(0xFF283247),
        ink: Color(0xFFF5F1E8),
        inkMuted: Color(0xFFA9B2C3),
        inkSubtle: Color(0xFF6D778B),
        terracotta: Color(0xFFD29B6C),
        carmine: Color(0xFFE07A68),
        celestial: Color(0xFFB8C7E0),
        celestialSoft: Color(0x1FB8C7E0),
        terracottaSoft: Color(0x22D29B6C),
        dockBackground: Color(0xEE101622),
        glowCenter: Color(0x24D29B6C),
      );
    }

    return const SakeenahSanctuaryPalette(
      isDark: false,
      canvas: Color(0xFFF4EFE6),
      surface: Color(0xFFFCF9F4),
      surfaceMuted: Color(0xFFEAE2D4),
      hairline: Color(0xFFD6CBB8),
      ink: Color(0xFF161412),
      inkMuted: Color(0xFF5A5248),
      inkSubtle: Color(0xFF8C8173),
      terracotta: Color(0xFFA8583B),
      carmine: Color(0xFF8C2D2D),
      celestial: Color(0xFF1A253B),
      celestialSoft: Color(0x141A253B),
      terracottaSoft: Color(0x1AA8583B),
      dockBackground: Color(0xF5FCF9F4),
      glowCenter: Color(0x1CA8583B),
    );
  }
}

/// خط فاصل سويسري دقيق (0.7px)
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
      height: 0.7,
      width: double.infinity,
      color: palette.hairline,
    );
  }
}

/// رأس قسم تحريري بأسلوب سويسري (رقم فهرسي + عنوان حاد + وسم اختياري)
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
                fontSize: 12,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                letterSpacing: 1.2,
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
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: TextStyle(
                        color: palette.inkMuted,
                        fontSize: 12.5,
                      ),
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

/// مساحة طينية صامتة مع شريط ارتكاز سويسري جانبي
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
    final radius = BorderRadius.circular(18);
    return Material(
      color: elevated ? palette.surface : palette.surfaceMuted.withValues(alpha: 0.55),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: palette.hairline, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          decoration: hasSwissCarmineRule
              ? BoxDecoration(
                  border: BorderDirectional(
                    start: BorderSide(color: palette.carmine, width: 3.5),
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

/// شارة وسم مختصرة مستوحاة من الطباعة السويسرية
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
    final fg = accentCarmine ? palette.carmine : palette.terracotta;
    final bg = accentCarmine
        ? palette.carmine.withValues(alpha: 0.12)
        : palette.terracottaSoft;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Keep compact labels inside the available width on narrow phones/RTL.
        final maxTextWidth = constraints.maxWidth.isFinite
            ? (constraints.maxWidth - 20 - (icon == null ? 0 : 23))
                .clamp(0.0, 260.0)
                .toDouble()
            : 240.0;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: fg.withValues(alpha: 0.25), width: 0.7),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: fg),
                const SizedBox(width: 5),
              ],
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxTextWidth),
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

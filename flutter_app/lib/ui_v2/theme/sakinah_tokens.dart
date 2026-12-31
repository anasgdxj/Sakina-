import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Unified surface mode: single source of truth replacing duplicate surface style settings.
enum SakinahSurfaceMode {
  light('light'),
  dark('dark'),
  glass('glass');

  final String id;
  const SakinahSurfaceMode(this.id);

  static SakinahSurfaceMode fromId(String? id) {
    return switch (id) {
      'dark' || 'obsidian_night' || 'charcoal_night' => SakinahSurfaceMode.dark,
      'glass' => SakinahSurfaceMode.glass,
      _ => SakinahSurfaceMode.light,
    };
  }
}

/// Design tokens for Sakinah UI v2 following Apple iOS HIG with strict mode separation.
@immutable
class SakinahPalette extends ThemeExtension<SakinahPalette> {
  final SakinahSurfaceMode mode;
  final bool isMishkat;
  final bool isDark;
  final bool useGlass;

  final Color background;
  final Color surface;
  final Color surfaceSecondary;
  final Color border;
  final Color divider;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  final Color accent;
  final Color accentSoft;
  final Color success;
  final Color danger;

  final Color navBackground;
  final Color arcTrack;
  final Color arcFill;

  const SakinahPalette({
    required this.mode,
    required this.isMishkat,
    required this.isDark,
    required this.useGlass,
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentSoft,
    required this.success,
    required this.danger,
    required this.navBackground,
    required this.arcTrack,
    required this.arcFill,
  });

  static SakinahPalette resolve({
    required SakinahSurfaceMode mode,
    required bool isMishkat,
  }) {
    if (isMishkat) {
      final glass = mode == SakinahSurfaceMode.glass;
      return SakinahPalette(
        mode: mode,
        isMishkat: true,
        isDark: true,
        useGlass: glass,
        background: const Color(0xFF0A0F1C),
        surface: glass ? const Color(0x9912192B) : const Color(0xFF12192B),
        surfaceSecondary: glass ? const Color(0x6619233A) : const Color(0xFF19233A),
        border: const Color(0x22E6CF9E),
        divider: const Color(0x18FFFFFF),
        textPrimary: const Color(0xFFF6F1E6),
        textSecondary: const Color(0xFFB5BDD0),
        textTertiary: const Color(0xFF7D879F),
        accent: const Color(0xFFE6CF9E),
        accentSoft: const Color(0x24E6CF9E),
        success: const Color(0xFF7BC49D),
        danger: const Color(0xFFE07A7A),
        navBackground: glass ? const Color(0xB30F1626) : const Color(0xFF0F1626),
        arcTrack: const Color(0x26E6CF9E),
        arcFill: const Color(0xFFE6CF9E),
      );
    }

    switch (mode) {
      case SakinahSurfaceMode.light:
        return const SakinahPalette(
          mode: SakinahSurfaceMode.light,
          isMishkat: false,
          isDark: false,
          useGlass: false,
          background: Color(0xFFF5F5F7),
          surface: Color(0xFFFFFFFF),
          surfaceSecondary: Color(0xFFEEEEF0),
          border: Color(0x0C000000),
          divider: Color(0x14000000),
          textPrimary: Color(0xFF1C1C1E),
          textSecondary: Color(0xFF636366),
          textTertiary: Color(0xFF8E8E93),
          accent: Color(0xFF8C6A32),
          accentSoft: Color(0x188C6A32),
          success: Color(0xFF2E7D5B),
          danger: Color(0xFFC94A4A),
          navBackground: Color(0xFFFDFDFD),
          arcTrack: Color(0x18000000),
          arcFill: Color(0xFF8C6A32),
        );

      case SakinahSurfaceMode.dark:
        return const SakinahPalette(
          mode: SakinahSurfaceMode.dark,
          isMishkat: false,
          isDark: true,
          useGlass: false,
          background: Color(0xFF0C0D10),
          surface: Color(0xFF16181D),
          surfaceSecondary: Color(0xFF1F2229),
          border: Color(0x0FFFFFFF),
          divider: Color(0x14FFFFFF),
          textPrimary: Color(0xFFF2F2F7),
          textSecondary: Color(0xFFA1A1AA),
          textTertiary: Color(0xFF71717A),
          accent: Color(0xFFE8CFA0),
          accentSoft: Color(0x22E8CFA0),
          success: Color(0xFF5FB88A),
          danger: Color(0xFFE57373),
          navBackground: Color(0xFF14161B),
          arcTrack: Color(0x1FFFFFFF),
          arcFill: Color(0xFFE8CFA0),
        );

      case SakinahSurfaceMode.glass:
        return const SakinahPalette(
          mode: SakinahSurfaceMode.glass,
          isMishkat: false,
          isDark: false,
          useGlass: true,
          background: Color(0xFFF1F4F6),
          surface: Color(0xB8FFFFFF),
          surfaceSecondary: Color(0x88FFFFFF),
          border: Color(0x80FFFFFF),
          divider: Color(0x1A1C1C1E),
          textPrimary: Color(0xFF1A2026),
          textSecondary: Color(0xFF535E68),
          textTertiary: Color(0xFF7E8A94),
          accent: Color(0xFF7D5D2B),
          accentSoft: Color(0x1E7D5D2B),
          success: Color(0xFF287555),
          danger: Color(0xFFC24444),
          navBackground: Color(0xC8FFFFFF),
          arcTrack: Color(0x221A2026),
          arcFill: Color(0xFF7D5D2B),
        );
    }
  }

  static SakinahPalette of(BuildContext context) {
    return Theme.of(context).extension<SakinahPalette>() ??
        SakinahPalette.resolve(mode: SakinahSurfaceMode.light, isMishkat: false);
  }

  @override
  SakinahPalette copyWith({
    SakinahSurfaceMode? mode,
    bool? isMishkat,
    bool? isDark,
    bool? useGlass,
    Color? background,
    Color? surface,
    Color? surfaceSecondary,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accent,
    Color? accentSoft,
    Color? success,
    Color? danger,
    Color? navBackground,
    Color? arcTrack,
    Color? arcFill,
  }) {
    return SakinahPalette(
      mode: mode ?? this.mode,
      isMishkat: isMishkat ?? this.isMishkat,
      isDark: isDark ?? this.isDark,
      useGlass: useGlass ?? this.useGlass,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      success: success ?? this.success,
      danger: danger ?? this.danger,
      navBackground: navBackground ?? this.navBackground,
      arcTrack: arcTrack ?? this.arcTrack,
      arcFill: arcFill ?? this.arcFill,
    );
  }

  @override
  SakinahPalette lerp(ThemeExtension<SakinahPalette>? other, double t) {
    if (other is! SakinahPalette) return this;
    return SakinahPalette(
      mode: t < 0.5 ? mode : other.mode,
      isMishkat: t < 0.5 ? isMishkat : other.isMishkat,
      isDark: t < 0.5 ? isDark : other.isDark,
      useGlass: t < 0.5 ? useGlass : other.useGlass,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSecondary: Color.lerp(surfaceSecondary, other.surfaceSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      success: Color.lerp(success, other.success, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      navBackground: Color.lerp(navBackground, other.navBackground, t)!,
      arcTrack: Color.lerp(arcTrack, other.arcTrack, t)!,
      arcFill: Color.lerp(arcFill, other.arcFill, t)!,
    );
  }
}

/// Typography helpers enforcing IBMPlexSansArabic + tabular figures and KFGQPC Hafs V30.
class SakinahType {
  const SakinahType._();

  static const String uiFont = 'IBMPlexSansArabic';
  static const String quranFont = 'KFGQPC Hafs V30';
  static const Cubic springCurve = Cubic(0.22, 1.12, 0.36, 1.0);

  static TextStyle ui({
    double size = 15,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double? height,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: uiFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static TextStyle numeric({
    double size = 16,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? height,
  }) {
    return ui(
      size: size,
      weight: weight,
      color: color,
      height: height,
      tabular: true,
    );
  }

  static TextStyle quran({
    double size = 24,
    Color? color,
    double height = 2.05,
  }) {
    return TextStyle(
      fontFamily: quranFont,
      fontSize: size,
      color: color,
      height: height < 2.0 ? 2.0 : height,
      fontWeight: FontWeight.w400,
      fontFeatures: const [
        FontFeature.enable('mark'),
        FontFeature.enable('mkmk'),
        FontFeature.enable('liga'),
        FontFeature.enable('calt'),
      ],
    );
  }
}

/// Live pearlescent backdrop for glass mode; solid canvas for light/dark/mishkat.
class SakinahBackdrop extends StatelessWidget {
  final Widget child;

  const SakinahBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    if (!palette.useGlass) {
      return ColoredBox(color: palette.background, child: child);
    }

    if (palette.isMishkat) {
      return DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0A0F1C),
              Color(0xFF101A2F),
              Color(0xFF0B1222),
            ],
          ),
        ),
        child: child,
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Color(0xFFEAF2F8), // Soft sky
                Color(0xFFF5EDE2), // Warm sand
                Color(0xFFE5F2EC), // Gentle mint
              ],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Core surface container:
/// - Light & Dark: solid fill, 1px hairline border, ZERO blur, ZERO glow.
/// - Glass: BackdropFilter(sigma: 26) only when palette.useGlass == true.
class SakinahSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;

  const SakinahSurface({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.radius = 20,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final borderRadius = BorderRadius.circular(radius);
    final fill = color ?? palette.surface;

    Widget content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: borderRadius,
        border: Border.all(color: palette.border, width: 1),
      ),
      child: child,
    );

    if (palette.useGlass) {
      content = ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: content,
        ),
      );
    }

    if (onTap != null) {
      content = SakinahPressScale(
        onTap: onTap,
        child: content,
      );
    }

    if (margin != null) {
      content = Padding(padding: margin!, child: content);
    }
    return content;
  }
}

/// Tactile Apple-style press feedback: AnimatedScale(0.965) + spring curve + HapticFeedback.
class SakinahPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enableHaptic;

  const SakinahPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.enableHaptic = true,
  });

  @override
  State<SakinahPressScale> createState() => _SakinahPressScaleState();
}

class _SakinahPressScaleState extends State<SakinahPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null ? (_) => _setPressed(true) : null,
      onTapUp: widget.onTap != null ? (_) => _setPressed(false) : null,
      onTapCancel: widget.onTap != null ? () => _setPressed(false) : null,
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.enableHaptic) {
                HapticFeedback.selectionClick();
              }
              widget.onTap!();
            },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: SakinahType.springCurve,
        child: widget.child,
      ),
    );
  }
}

/// iOS Inset Grouped section container for Settings and Zad tools.
class SakinahInsetGroup extends StatelessWidget {
  final String? header;
  final String? footer;
  final List<Widget> children;

  const SakinahInsetGroup({
    super.key,
    this.header,
    this.footer,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Text(
              header!,
              style: SakinahType.ui(
                size: 13,
                weight: FontWeight.w600,
                color: palette.textSecondary,
              ),
            ),
          ),
        SakinahSurface(
          radius: 16,
          child: Column(
            children: [
              for (int i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 16),
                    child: Divider(
                      height: 1,
                      thickness: 0.6,
                      color: palette.divider,
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
            child: Text(
              footer!,
              style: SakinahType.ui(
                size: 12,
                color: palette.textTertiary,
                height: 1.4,
              ),
            ),
          ),
      ],
    );
  }
}

/// Monoline crescent/star icon painted with strokeWidth: 1.6 (no emojis).
class SakinahMonolineCrescent extends StatelessWidget {
  final double size;
  final Color color;

  const SakinahMonolineCrescent({
    super.key,
    this.size = 20,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _CrescentPainter(color),
    );
  }
}

class _CrescentPainter extends CustomPainter {
  final Color color;
  _CrescentPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final r = size.width * 0.42;
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final path = Path()
      ..addArc(
        Rect.fromCircle(center: center, radius: r),
        -0.9,
        4.3,
      );
    canvas.drawPath(path, paint);

    // Subtle inner arc to form crescent
    final innerCenter = Offset(size.width * 0.62, size.height * 0.42);
    final innerPath = Path()
      ..addArc(
        Rect.fromCircle(center: innerCenter, radius: r * 0.72),
        1.1,
        2.6,
      );
    canvas.drawPath(innerPath, paint);
  }

  @override
  bool shouldRepaint(covariant _CrescentPainter oldDelegate) =>
      oldDelegate.color != color;
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../data/transition_preferences.dart';

class TransitionScene extends StatefulWidget {
  final Duration duration;
  final VoidCallback onFinished;
  final bool isArabic;
  final Color? destinationBackgroundColor;
  final Color? destinationSurfaceColor;
  final Color? destinationTextColor;
  final Color? destinationAccentColor;

  const TransitionScene({
    super.key,
    required this.onFinished,
    this.duration = const Duration(seconds: 4),
    this.isArabic = true,
    this.destinationBackgroundColor,
    this.destinationSurfaceColor,
    this.destinationTextColor,
    this.destinationAccentColor,
  });

  @override
  State<TransitionScene> createState() => _TransitionSceneState();
}

class _TransitionSceneState extends State<TransitionScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _crescentAnimation;
  late final Animation<double> _crescentScaleAnimation;
  late final Animation<double> _lanternAnimation;
  late final Animation<double> _backgroundAnimation;
  late final Animation<double> _blessingTextAnimation;
  late final Animation<double> _welcomeTextAnimation;

  bool _soundEnabled = TransitionPreferences.defaultSoundEnabled;
  bool _crescentHapticSent = false;
  bool _lanternHapticSent = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _crescentAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.27, curve: Curves.easeOutCubic),
    );
    _crescentScaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.27, curve: Curves.easeOutBack),
    );
    _lanternAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.23, 0.55, curve: Curves.easeInOutCubic),
    );
    _backgroundAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.55, 0.80, curve: Curves.easeInOutCubic),
    );
    _blessingTextAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.80, 0.91, curve: Curves.easeOutCubic),
    );
    _welcomeTextAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.90, 1.0, curve: Curves.easeOutCubic),
    );

    _controller.addListener(_handleAnimationFeedback);
    _controller.addStatusListener(_handleAnimationStatus);
    unawaited(_loadSoundPreference());
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant TransitionScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
  }

  Future<void> _loadSoundPreference() async {
    final enabled = await TransitionPreferences.loadSoundEnabled();
    if (!mounted) return;
    _soundEnabled = enabled;
  }

  void _handleAnimationFeedback() {
    final progress = _controller.value;

    if (!_crescentHapticSent && progress >= 0.27) {
      _crescentHapticSent = true;
      _sendLightHaptic();
    }

    if (!_lanternHapticSent && progress >= 0.55) {
      _lanternHapticSent = true;
      _sendLightHaptic();
      if (_soundEnabled) _playSoftChime();
    }
  }

  void _sendLightHaptic() {
    unawaited(HapticFeedback.lightImpact().catchError((Object _) {}));
  }

  void _playSoftChime() {
    unawaited(SystemSound.play(SystemSoundType.click).catchError((Object _) {}));
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _finished || !mounted) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_handleAnimationFeedback)
      ..removeStatusListener(_handleAnimationStatus)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final targetBackground =
        widget.destinationBackgroundColor ?? theme.scaffoldBackgroundColor;
    final targetSurface =
        widget.destinationSurfaceColor ?? theme.colorScheme.surface;
    final targetText = widget.destinationTextColor ?? theme.colorScheme.onSurface;
    final targetAccent = widget.destinationAccentColor ?? theme.colorScheme.primary;

    return Scaffold(
      backgroundColor: const Color(0xFF070D1B),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final progress = _backgroundAnimation.value;
          final topColor = Color.lerp(
            const Color(0xFF050A17),
            targetBackground,
            progress,
          )!;
          final bottomColor = Color.lerp(
            const Color(0xFF17264A),
            targetSurface,
            progress,
          )!;
          final titleColor = Color.lerp(AppColors.ivory, targetText, progress)!;
          final accentColor = Color.lerp(AppColors.gold, targetAccent, progress)!;

          return DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [topColor, bottomColor],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 132,
                        height: 104,
                        child: FadeTransition(
                          opacity: _crescentAnimation,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.55, end: 1.0)
                                .animate(_crescentScaleAnimation),
                            child: Transform.translate(
                              offset: Offset(
                                0,
                                (1 - _crescentAnimation.value) * 14,
                              ),
                              child: Icon(
                                Icons.nightlight_round,
                                size: 78,
                                color: accentColor,
                                shadows: [
                                  Shadow(
                                    color: accentColor.withValues(alpha: 0.55),
                                    blurRadius: 22,
                                  ),
                                  Shadow(
                                    color: accentColor.withValues(alpha: 0.28),
                                    blurRadius: 44,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      FadeTransition(
                        opacity: _lanternAnimation,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.82, end: 1.0)
                              .animate(_lanternAnimation),
                          child: CustomPaint(
                            size: const Size(172, 178),
                            painter: _RamadanLanternPainter(
                              openProgress: _lanternAnimation.value,
                              color: accentColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _AnimatedGreeting(
                        animation: _blessingTextAnimation,
                        text: widget.isArabic ? 'رمضان مبارك' : 'Ramadan Mubarak',
                        color: titleColor,
                        fontSize: 34,
                      ),
                      const SizedBox(height: 7),
                      _AnimatedGreeting(
                        animation: _welcomeTextAnimation,
                        text: widget.isArabic
                            ? 'أهلًا بك في عالم سكينة'
                            : 'Welcome to the world of Sakeenah',
                        color: titleColor.withValues(alpha: 0.9),
                        fontSize: 21,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AnimatedGreeting extends StatelessWidget {
  final Animation<double> animation;
  final String text;
  final Color color;
  final double fontSize;

  const _AnimatedGreeting({
    required this.animation,
    required this.text,
    required this.color,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, (1 - animation.value) * 12),
          child: child,
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.tajawal(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
      ),
    );
  }
}

class _RamadanLanternPainter extends CustomPainter {
  final double openProgress;
  final Color color;

  const _RamadanLanternPainter({
    required this.openProgress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final metal = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final softGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          color.withValues(alpha: 0.38 * openProgress),
          color.withValues(alpha: 0.10 * openProgress),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(center: Offset(centerX, 96), radius: 76),
      );

    canvas.drawCircle(Offset(centerX, 96), 74, softGlow);

    final chain = Path()
      ..moveTo(centerX, 5)
      ..lineTo(centerX, 29)
      ..quadraticBezierTo(centerX - 8, 35, centerX, 41)
      ..quadraticBezierTo(centerX + 8, 35, centerX, 29);
    canvas.drawPath(chain, metal);

    final cap = Path()
      ..moveTo(centerX - 42, 48)
      ..quadraticBezierTo(centerX, 34, centerX + 42, 48)
      ..lineTo(centerX + 33, 57)
      ..lineTo(centerX - 33, 57)
      ..close();
    canvas.drawPath(
      cap,
      Paint()
        ..color = color.withValues(alpha: 0.22)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(cap, metal);

    final bodyRect = Rect.fromLTRB(centerX - 34, 58, centerX + 34, 137);
    final body = RRect.fromRectAndRadius(
      bodyRect,
      const Radius.circular(10),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.30 + 0.22 * openProgress),
            color.withValues(alpha: 0.06 + 0.08 * openProgress),
          ],
        ).createShader(bodyRect),
    );

    final doorShift = 25 * openProgress;
    final leftDoor = Path()
      ..moveTo(centerX - 34, 59)
      ..lineTo(centerX - 47 - doorShift, 68)
      ..lineTo(centerX - 47 - doorShift, 128)
      ..lineTo(centerX - 34, 137)
      ..close();
    final rightDoor = Path()
      ..moveTo(centerX + 34, 59)
      ..lineTo(centerX + 47 + doorShift, 68)
      ..lineTo(centerX + 47 + doorShift, 128)
      ..lineTo(centerX + 34, 137)
      ..close();

    final doorFill = Paint()
      ..color = color.withValues(alpha: 0.20 + 0.18 * openProgress)
      ..style = PaintingStyle.fill;
    canvas
      ..drawPath(leftDoor, doorFill)
      ..drawPath(rightDoor, doorFill)
      ..drawPath(leftDoor, metal)
      ..drawPath(rightDoor, metal);

    canvas.drawRRect(
      body,
      metal,
    );

    final innerLight = Paint()
      ..color = color.withValues(alpha: 0.72 * openProgress)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(centerX, 75),
      Offset(centerX, 117),
      innerLight,
    );

    final lowerFrame = Path()
      ..moveTo(centerX - 36, 138)
      ..lineTo(centerX, 155)
      ..lineTo(centerX + 36, 138);
    canvas.drawPath(lowerFrame, metal);
    canvas.drawLine(
      Offset(centerX - 22, 158),
      Offset(centerX + 22, 158),
      metal,
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanLanternPainter oldDelegate) {
    return oldDelegate.openProgress != openProgress ||
        oldDelegate.color != color;
  }
}

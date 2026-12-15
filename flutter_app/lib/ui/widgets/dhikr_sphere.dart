import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/sakeenah_theme.dart';

/// Animated circular counter with a progress ring and a shared app counter.
class DhikrSphere extends StatelessWidget {
  final SakeenahSanctuaryPalette palette;
  final int count;
  final int target;
  final int animationSeed;
  final VoidCallback onTap;

  const DhikrSphere({
    super.key,
    required this.palette,
    required this.count,
    required this.target,
    required this.animationSeed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final safeTarget = target < 1 ? 1 : target;
    final progress = (count % safeTarget) / safeTarget;
    return Center(
      child: GestureDetector(
        key: const ValueKey('dhikr-sphere-tap'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(animationSeed),
          tween: Tween(begin: 0.94, end: 1.0),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
          child: SizedBox(
            width: 176,
            height: 176,
            child: CustomPaint(
              painter: _DhikrSpherePainter(palette: palette, progress: progress),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      count.toString(),
                      style: TextStyle(
                        color: palette.ink,
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text('/ ' + safeTarget.toString(), style: TextStyle(color: palette.inkMuted, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DhikrSpherePainter extends CustomPainter {
  final SakeenahSanctuaryPalette palette;
  final double progress;

  const _DhikrSpherePainter({required this.palette, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.41;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [palette.glowCenter, palette.terracottaSoft, palette.surface],
          stops: const [0, .62, 1],
        ).createShader(bounds),
    );
    canvas.drawCircle(center, radius, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = palette.hairline);
    canvas.drawCircle(center, radius + 8, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = palette.terracotta.withValues(alpha: .35));
    canvas.drawCircle(center, radius - 12, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = palette.celestial.withValues(alpha: .24));
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = palette.carmine;
    canvas.drawArc(bounds.deflate(1.4), -math.pi / 2, math.pi * 2 * progress, false, ring);
    final angle = -math.pi / 2 + math.pi * 2 * progress;
    final marker = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
    canvas.drawCircle(marker, 5, Paint()..color = palette.terracotta);
  }

  @override
  bool shouldRepaint(covariant _DhikrSpherePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.palette != palette;
}

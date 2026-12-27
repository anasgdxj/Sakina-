import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/bridge/android_native_bridge.dart';
import '../../../design/sakeenah_v4_tokens.dart';

class QiblaCompassScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final double latitude;
  final double longitude;

  const QiblaCompassScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.latitude,
    required this.longitude,
  });

  @override
  State<QiblaCompassScreen> createState() => _QiblaCompassScreenState();
}

class _QiblaCompassScreenState extends State<QiblaCompassScreen> {
  StreamSubscription<double>? _subscription;
  double? _azimuth;
  String? _error;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  static const double _kaabaLatitude = 21.4225;
  static const double _kaabaLongitude = 39.8262;

  double get _qiblaBearing {
    final latitude = widget.latitude * math.pi / 180;
    final kaabaLatitude = _kaabaLatitude * math.pi / 180;
    final longitudeDelta = (_kaabaLongitude - widget.longitude) * math.pi / 180;
    final y = math.sin(longitudeDelta) * math.cos(kaabaLatitude);
    final x = math.cos(latitude) * math.sin(kaabaLatitude) -
        math.sin(latitude) * math.cos(kaabaLatitude) * math.cos(longitudeDelta);
    final bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }

  double get _relativeAngle {
    final heading = _azimuth ?? 0;
    final relative = (_qiblaBearing - heading + 360) % 360;
    return relative * math.pi / 180;
  }

  @override
  void initState() {
    super.initState();
    _subscription = AndroidNativeBridge.observeQiblaAzimuth(
      latitude: widget.latitude,
      longitude: widget.longitude,
    ).listen(
      (value) {
        if (!mounted || !value.isFinite) return;
        setState(() {
          _azimuth = (value + 360) % 360;
          _error = null;
        });
      },
      onError: (Object error) {
        if (!mounted) return;
        setState(() => _error = error.toString());
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    return Scaffold(
      backgroundColor: palette.canvas,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(22, 16, 22, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(
                          _isArabic ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
                          color: palette.ink,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _isArabic ? 'اتجاه القبلة' : 'Qibla direction',
                          textAlign: TextAlign.center,
                          style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                  const SizedBox(height: 34),
                  Center(
                    child: Text(
                      _isArabic ? 'من موقعك إلى مكة' : 'From your location to Makkah',
                      style: SakeenahV4Type.meta(palette),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: SizedBox(
                      width: 290,
                      height: 290,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size.square(290),
                            painter: _CompassPainter(
                              line: palette.line,
                              mineral: palette.mineral,
                              copper: palette.copper,
                              inkMuted: palette.inkMuted,
                            ),
                          ),
                          Transform.rotate(
                            angle: _relativeAngle,
                            child: Icon(
                              Icons.navigation_rounded,
                              size: 78,
                              color: palette.copper,
                              shadows: [
                                Shadow(
                                  color: palette.copper.withValues(alpha: 0.18),
                                  blurRadius: 18,
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            bottom: 24,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: palette.mineral,
                                shape: BoxShape.circle,
                                border: Border.all(color: palette.canvas, width: 3),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: Text(
                      '${_qiblaBearing.toStringAsFixed(1)}°',
                      style: TextStyle(
                        color: palette.copper,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Center(
                    child: Text(
                      _azimuth == null
                          ? (_isArabic
                              ? 'حرّك الهاتف بشكل الرقم 8 لمعايرة البوصلة'
                              : 'Move your phone in a figure-eight to calibrate the compass')
                          : (_isArabic
                              ? 'اتجاه القبلة محسوب من الشمال الحقيقي'
                              : 'Qibla bearing from true north'),
                      textAlign: TextAlign.center,
                      style: SakeenahV4Type.meta(palette),
                    ),
                  ),
                  if (_azimuth == null) ...[
                    const SizedBox(height: 16),
                    Center(
                      child: SizedBox(
                        width: 36,
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          backgroundColor: palette.line,
                          color: palette.mineral,
                        ),
                      ),
                    ),
                  ],
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: SakeenahV4Type.meta(palette).copyWith(color: palette.negative),
                    ),
                  ],
                  const SizedBox(height: 28),
                  Divider(color: palette.line, height: 1),
                  const SizedBox(height: 17),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isArabic ? 'إحداثيات الموقع' : 'Location coordinates',
                          style: SakeenahV4Type.meta(palette),
                        ),
                      ),
                      Text(
                        '${widget.latitude.toStringAsFixed(3)}, ${widget.longitude.toStringAsFixed(3)}',
                        style: TextStyle(
                          color: palette.ink,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _isArabic
                        ? 'اترك الهاتف بعيداً عن الأجسام المعدنية ومكبرات الصوت أثناء المعايرة.'
                        : 'Keep the phone away from metal objects and speakers while calibrating.',
                    style: SakeenahV4Type.meta(palette),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final Color line;
  final Color mineral;
  final Color copper;
  final Color inkMuted;

  const _CompassPainter({
    required this.line,
    required this.mineral,
    required this.copper,
    required this.inkMuted,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.43;
    final outer = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final inner = Paint()
      ..color = line.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    canvas.drawCircle(center, radius, outer);
    canvas.drawCircle(center, radius * 0.73, inner);

    final tick = Paint()
      ..color = mineral
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    final major = Paint()
      ..color = copper
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    for (var index = 0; index < 72; index++) {
      final angle = index * math.pi / 36 - math.pi / 2;
      final isMajor = index % 6 == 0;
      final startRadius = radius * (isMajor ? 0.86 : 0.91);
      final endRadius = radius * 0.97;
      final start = Offset(
        center.dx + startRadius * math.cos(angle),
        center.dy + startRadius * math.sin(angle),
      );
      final end = Offset(
        center.dx + endRadius * math.cos(angle),
        center.dy + endRadius * math.sin(angle),
      );
      canvas.drawLine(start, end, isMajor ? major : tick);
    }

    _drawLabel(canvas, center, radius, 'N', 0, inkMuted);
    _drawLabel(canvas, center, radius, 'E', 90, inkMuted);
    _drawLabel(canvas, center, radius, 'S', 180, inkMuted);
    _drawLabel(canvas, center, radius, 'W', 270, inkMuted);
  }

  void _drawLabel(
    Canvas canvas,
    Offset center,
    double radius,
    String label,
    double degrees,
    Color color,
  ) {
    final angle = (degrees - 90) * math.pi / 180;
    final position = Offset(
      center.dx + radius * 1.12 * math.cos(angle),
      center.dy + radius * 1.12 * math.sin(angle),
    );
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(position.dx - painter.width / 2, position.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.line != line ||
      oldDelegate.mineral != mineral ||
      oldDelegate.copper != copper ||
      oldDelegate.inkMuted != inkMuted;
}

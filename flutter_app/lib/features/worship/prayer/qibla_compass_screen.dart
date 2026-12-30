import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_qiblah/flutter_qiblah.dart';
import 'package:geolocator/geolocator.dart';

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
  StreamSubscription<QiblahDirection>? _subscription;
  QiblahDirection? _direction;
  bool _loading = true;
  bool _sensorAvailable = false;
  String? _sensorMessage;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  double get _staticBearing {
    const kaabaLatitude = 21.422487;
    const kaabaLongitude = 39.826206;
    final lat = widget.latitude * math.pi / 180;
    final kaabaLat = kaabaLatitude * math.pi / 180;
    final longitudeDelta = (kaabaLongitude - widget.longitude) * math.pi / 180;
    final y = math.sin(longitudeDelta) * math.cos(kaabaLat);
    final x = math.cos(lat) * math.sin(kaabaLat) -
        math.sin(lat) * math.cos(kaabaLat) * math.cos(longitudeDelta);
    final bearing = math.atan2(y, x) * 180 / math.pi;
    return (bearing + 360) % 360;
  }

  @override
  void initState() {
    super.initState();
    _startCompass();
  }

  Future<void> _startCompass() async {
    setState(() {
      _loading = true;
      _sensorMessage = null;
    });
    try {
      final locationEnabled = await Geolocator.isLocationServiceEnabled();
      if (!locationEnabled) {
        _setSensorFallback(
          _isArabic
              ? 'خدمة الموقع غير مفعّلة. اتجاه القبلة الثابت محسوب لمدينتك.'
              : 'Location services are off. The static bearing uses your selected city.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _setSensorFallback(
          _isArabic
              ? 'لم يُمنح إذن الموقع للبوصلة. يظهر اتجاه القبلة الثابت لمدينتك.'
              : 'Location permission was not granted. Showing the selected-city bearing.',
        );
        return;
      }

      final supported = await FlutterQiblah.androidDeviceSensorSupport();
      if (supported == false) {
        _setSensorFallback(
          _isArabic
              ? 'مستشعر البوصلة غير متاح في هذا الجهاز. يظهر الاتجاه الثابت.'
              : 'A compass sensor is unavailable. Showing the static bearing.',
        );
        return;
      }

      await _subscription?.cancel();
      _subscription = FlutterQiblah.qiblahStream.listen(
        (value) {
          if (!mounted ||
              !value.qiblah.isFinite ||
              !value.direction.isFinite ||
              !value.offset.isFinite) {
            return;
          }
          setState(() {
            _direction = value;
            _sensorAvailable = true;
            _loading = false;
            _sensorMessage = null;
          });
        },
        onError: (Object error) {
          if (!mounted) return;
          _setSensorFallback(
            _isArabic
                ? 'تعذّرت قراءة المستشعر. يمكنك استخدام الاتجاه الثابت.'
                : 'The compass sensor could not be read. The static bearing remains available.',
          );
        },
      );
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (mounted && _loading) {
        setState(() => _loading = false);
      }
    } on PlatformException catch (error) {
      _setSensorFallback(
        error.message ??
            (_isArabic ? 'تعذّر تشغيل البوصلة.' : 'Could not start the compass.'),
      );
    } catch (_) {
      _setSensorFallback(
        _isArabic
            ? 'تعذّر تشغيل البوصلة. تحقق من أذونات الموقع والمستشعر.'
            : 'The compass could not start. Check location permission and device sensors.',
      );
    }
  }

  void _setSensorFallback(String message) {
    if (!mounted) return;
    setState(() {
      _sensorAvailable = false;
      _loading = false;
      _sensorMessage = message;
      _direction = null;
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    FlutterQiblah().dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final qiblaBearing = _staticBearing;
    final compassDirection = _direction?.direction ?? 0;
    final relativeQibla = _sensorAvailable
        ? (qiblaBearing - _direction!.direction + 360) % 360
        : qiblaBearing;
    final arrowAngle = relativeQibla * math.pi / 180;
    final displayedOffset = _sensorAvailable ? _direction!.offset : qiblaBearing;

    return Scaffold(
      backgroundColor: palette.isGlass ? Colors.transparent : palette.canvas,
      body: SakeenahV4Backdrop(
        palette: palette,
        child: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: Icon(
                          _isArabic
                              ? Icons.arrow_forward_rounded
                              : Icons.arrow_back_rounded,
                          color: palette.ink,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          _isArabic ? 'اتجاه القبلة' : 'Qibla direction',
                          textAlign: TextAlign.center,
                          style: SakeenahV4Type.section(palette).copyWith(fontSize: 19),
                        ),
                      ),
                      const SizedBox(width: 44),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(
                    _isArabic ? 'من مدينتك إلى الكعبة' : 'From your location to the Kaaba',
                    textAlign: TextAlign.center,
                    style: SakeenahV4Type.meta(palette),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: SizedBox(
                      width: 300,
                      height: 300,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size.square(300),
                            painter: _CompassPainter(
                              line: palette.line,
                              mineral: palette.mineral,
                              copper: palette.copper,
                              inkMuted: palette.inkMuted,
                            ),
                          ),
                          Transform.rotate(
                            angle: -arrowAngle,
                            child: Icon(
                              Icons.navigation_rounded,
                              size: 100,
                              color: palette.copper,
                              shadows: [
                                Shadow(
                                  color: palette.copper.withValues(alpha: 0.24),
                                  blurRadius: 18,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 17,
                            height: 17,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: palette.ink,
                              border: Border.all(color: palette.surfaceRaised, width: 3),
                            ),
                          ),
                          Positioned(
                            top: 38,
                            child: Text(
                              _isArabic ? 'شمال' : 'NORTH',
                              style: SakeenahV4Type.meta(palette).copyWith(
                                color: palette.inkMuted,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      _isArabic
                          ? displayedOffset.toStringAsFixed(1) + '° من الشمال'
                          : displayedOffset.toStringAsFixed(1) + '° from north',
                      style: SakeenahV4Type.display(palette).copyWith(
                        fontSize: 27,
                        color: palette.copper,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Center(
                    child: Text(
                      _sensorAvailable
                          ? (_isArabic
                              ? 'اتجاه الجهاز: ' + compassDirection.toStringAsFixed(0) + '°'
                              : 'Device heading: ' + compassDirection.toStringAsFixed(0) + '°')
                          : (_isArabic
                              ? 'الاتجاه ثابت وفق المدينة المختارة'
                              : 'Static bearing for the selected city'),
                      style: SakeenahV4Type.meta(palette),
                    ),
                  ),
                  if (_loading) ...[
                    const SizedBox(height: 17),
                    const Center(
                      child: SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ],
                  if (_sensorMessage != null) ...[
                    const SizedBox(height: 17),
                    Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: palette.surfaceRaised,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.line),
                      ),
                      child: Text(
                        _sensorMessage!,
                        textAlign: TextAlign.center,
                        style: SakeenahV4Type.meta(palette),
                      ),
                    ),
                  ],
                  const SizedBox(height: 17),
                  OutlinedButton.icon(
                    onPressed: _loading ? null : _startCompass,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(_isArabic ? 'إعادة معايرة البوصلة' : 'Refresh compass'),
                  ),
                  const SizedBox(height: 13),
                  Text(
                    _isArabic
                        ? 'أبعد الهاتف عن الأجسام المعدنية ومكبرات الصوت، وحرّكه بشكل رقم ٨ عند الحاجة إلى المعايرة.'
                        : 'Keep the phone away from metal and speakers. Move it in a figure-eight to recalibrate when needed.',
                    textAlign: TextAlign.center,
                    style: SakeenahV4Type.meta(palette),
                  ),
                ]),
              ),
            ),
          ],
        ),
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
    final radius = size.width * 0.42;
    final outer = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final inner = Paint()
      ..color = line.withValues(alpha: 0.62)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    canvas.drawCircle(center, radius, outer);
    canvas.drawCircle(center, radius * 0.72, inner);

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
      final start = Offset(
        center.dx + startRadius * math.cos(angle),
        center.dy + startRadius * math.sin(angle),
      );
      final end = Offset(
        center.dx + radius * 0.97 * math.cos(angle),
        center.dy + radius * 0.97 * math.sin(angle),
      );
      canvas.drawLine(start, end, isMajor ? major : tick);
    }

    _drawLabel(canvas, center, radius, 'N', 0);
    _drawLabel(canvas, center, radius, 'E', 90);
    _drawLabel(canvas, center, radius, 'S', 180);
    _drawLabel(canvas, center, radius, 'W', 270);
  }

  void _drawLabel(Canvas canvas, Offset center, double radius, String label, double degrees) {
    final angle = (degrees - 90) * math.pi / 180;
    final position = Offset(
      center.dx + radius * 1.12 * math.cos(angle),
      center.dy + radius * 1.12 * math.sin(angle),
    );
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(color: inkMuted, fontSize: 11, fontWeight: FontWeight.w700),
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

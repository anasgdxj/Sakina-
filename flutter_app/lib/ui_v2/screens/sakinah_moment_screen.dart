import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/sakinah_tokens.dart';

class SakinahMomentScreen extends StatefulWidget {
  final String languageCode;
  final VoidCallback onCompleteToMushaf;

  const SakinahMomentScreen({
    super.key,
    required this.languageCode,
    required this.onCompleteToMushaf,
  });

  @override
  State<SakinahMomentScreen> createState() => _SakinahMomentScreenState();
}

class _SakinahMomentScreenState extends State<SakinahMomentScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathCtrl;
  Timer? _countdownTimer;
  int _secondsRemaining = 60;
  bool _isInhale = true;

  @override
  void initState() {
    super.initState();
    _breathCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..addStatusListener((status) {
        if (!mounted) return;
        if (status == AnimationStatus.completed) {
          HapticFeedback.selectionClick();
          setState(() => _isInhale = false);
          _breathCtrl.reverse();
        } else if (status == AnimationStatus.dismissed) {
          HapticFeedback.selectionClick();
          setState(() => _isInhale = true);
          _breathCtrl.forward();
        }
      });

    _breathCtrl.forward();

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_secondsRemaining <= 1) {
        timer.cancel();
        HapticFeedback.mediumImpact();
        Navigator.of(context).pop();
        widget.onCompleteToMushaf();
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _breathCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isAr = widget.languageCode == 'ar';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SakinahBackdrop(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: SakinahPressScale(
                    onTap: () => Navigator.of(context).pop(),
                    child: Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 28,
                      color: palette.textTertiary,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  isAr ? 'لحظة سَكِينَة' : 'Sakinah Moment',
                  style: SakinahType.ui(
                    size: 14,
                    weight: FontWeight.w700,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 28),
                AnimatedBuilder(
                  animation: _breathCtrl,
                  builder: (context, _) {
                    final scale = 0.78 + (_breathCtrl.value * 0.28);
                    return Transform.scale(
                      scale: scale,
                      child: Container(
                        width: 196,
                        height: 196,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.accentSoft,
                          border: Border.all(
                            color: palette.accent,
                            width: 1.8,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _isInhale
                                  ? (isAr ? 'شهيق هادئ' : 'Inhale')
                                  : (isAr ? 'زفير مطمئن' : 'Exhale'),
                              style: SakinahType.ui(
                                size: 17,
                                weight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '00:${_secondsRemaining.toString().padLeft(2, '0')}',
                              style: SakinahType.numeric(
                                size: 26,
                                weight: FontWeight.w800,
                                color: palette.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 36),
                Text(
                  '﴿ أَلَا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ ﴾',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: SakinahType.quran(
                    size: 26,
                    color: palette.textPrimary,
                    height: 2.05,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isAr ? 'سورة الرعد · ٢٨' : 'Surah Ar-Ra\'d · 28',
                  style: SakinahType.numeric(
                    size: 13,
                    color: palette.textSecondary,
                  ),
                ),
                const Spacer(),
                SakinahPressScale(
                  onTap: () {
                    Navigator.of(context).pop();
                    widget.onCompleteToMushaf();
                  },
                  child: Container(
                    height: 48,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: palette.border),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      isAr ? 'الانتقال لآخر موضع قراءة' : 'Continue to Mushaf',
                      style: SakinahType.ui(
                        size: 14.5,
                        weight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

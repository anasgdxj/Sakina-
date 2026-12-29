import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

class TransitionScene extends StatefulWidget {
  final Duration duration;
  final VoidCallback onFinished;
  final bool isArabic;

  const TransitionScene({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 3600),
    this.isArabic = true,
  });

  @override
  State<TransitionScene> createState() => _TransitionSceneState();
}

class _TransitionSceneState extends State<TransitionScene> {
  Timer? _completionTimer;

  @override
  void initState() {
    super.initState();
    _completionTimer = Timer(widget.duration, () {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _completionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isArabic ? 'أهلًا رمضان' : 'Welcome, Ramadan';
    final subtitle = widget.isArabic
        ? 'نسأل الله أن يجعله شهر سكينة ورحمة وقبول.'
        : 'May it be a month of peace, mercy and accepted worship.';

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF050D1E),
              AppColors.navy,
              AppColors.navySecondary,
            ],
          ),
        ),
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.82, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) {
              return Opacity(
                opacity: ((scale - 0.82) / 0.18).clamp(0.0, 1.0),
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 144,
                    height: 144,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.gold.withValues(alpha: 0.09),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.22),
                          blurRadius: 65,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.nightlight_round,
                      size: 82,
                      color: AppColors.gold,
                      shadows: [
                        Shadow(color: AppColors.gold, blurRadius: 24),
                        Shadow(color: AppColors.gold, blurRadius: 48),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.tajawal(
                      color: AppColors.ivory,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.tajawal(
                      color: AppColors.ivory.withValues(alpha: 0.74),
                      fontSize: 16,
                      height: 1.8,
                    ),
                  ),
                  const SizedBox(height: 30),
                  Container(
                    width: 48,
                    height: 2,
                    decoration: BoxDecoration(
                      color: AppColors.gold,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

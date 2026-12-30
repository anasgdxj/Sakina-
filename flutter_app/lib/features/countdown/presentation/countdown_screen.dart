import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

class CountdownScreen extends StatefulWidget {
  final DateTime startDate;
  final DateTime Function() clock;
  final bool isArabic;
  final VoidCallback? onDeveloperPreview;

  const CountdownScreen({
    super.key,
    required this.startDate,
    this.clock = DateTime.now,
    this.isArabic = true,
    this.onDeveloperPreview,
  });

  @override
  State<CountdownScreen> createState() => _CountdownScreenState();
}

class _CountdownScreenState extends State<CountdownScreen> {
  Timer? _timer;
  late DateTime _now;

  bool get _isArabic => widget.isArabic;

  @override
  void initState() {
    super.initState();
    _now = widget.clock();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = widget.clock());
    });
  }


  @override
  void didUpdateWidget(covariant CountdownScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startDate != widget.startDate ||
        oldWidget.clock != widget.clock) {
      _now = widget.clock();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration get _remaining {
    final difference = widget.startDate.difference(_now);
    return difference.isNegative ? Duration.zero : difference;
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final remaining = _remaining;
    final units = <(String, String)>[
      (_twoDigits(remaining.inDays), _isArabic ? 'أيام' : 'Days'),
      (_twoDigits(remaining.inHours % 24), _isArabic ? 'ساعات' : 'Hours'),
      (_twoDigits(remaining.inMinutes % 60), _isArabic ? 'دقائق' : 'Minutes'),
      (_twoDigits(remaining.inSeconds % 60), _isArabic ? 'ثوانٍ' : 'Seconds'),
    ];

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF071126),
              Color(0xFF0B1B3A),
              Color(0xFF16305E),
            ],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -100,
              left: -80,
              child: _AmbientGlow(size: 280, opacity: 0.13),
            ),
            const Positioned(
              right: -100,
              bottom: 40,
              child: _AmbientGlow(size: 300, opacity: 0.12),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: AppSpacing.sm),
                    Center(
                      child: GestureDetector(
                        key: const Key('ramadan-countdown-logo'),
                        onLongPress: widget.onDeveloperPreview,
                        child: const _GlowingCrescent(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'سَكِينَة',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.tajawal(
                        color: AppColors.ivory,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.2,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      _isArabic ? 'رمضان يقترب' : 'Ramadan is approaching',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.tajawal(
                        color: AppColors.ivory,
                        fontSize: 31,
                        height: 1.3,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _isArabic
                          ? 'لنستقبل الشهر بقلبٍ حاضر وخطواتٍ هادئة.'
                          : 'Prepare your heart and make room for meaningful days.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.tajawal(
                        color: AppColors.ivory.withValues(alpha: 0.72),
                        fontSize: 15,
                        height: 1.7,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        for (var index = 0; index < units.length; index++) ...[
                          if (index > 0) const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: _CountdownUnit(
                              value: units[index].$1,
                              label: units[index].$2,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _isArabic
                          ? 'الموعد متوقع فلكيًا ويتأكد برؤية الهلال'
                          : 'The date is an astronomical estimate, confirmed by moon sighting.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.tajawal(
                        color: AppColors.ivory.withValues(alpha: 0.58),
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      _isArabic ? 'استعد لرمضان' : 'Prepare for Ramadan',
                      style: GoogleFonts.tajawal(
                        color: AppColors.gold,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _PreparationCard(
                      icon: Icons.menu_book_rounded,
                      title: _isArabic ? 'ورد قبل رمضان' : 'Quran before Ramadan',
                      description: _isArabic
                          ? 'ابدأ بورد يسير وثابت من القرآن.'
                          : 'Build a small, consistent Quran reading habit.',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _PreparationCard(
                      icon: Icons.event_available_rounded,
                      title: _isArabic ? 'قضاء الصيام' : 'Make up missed fasts',
                      description: _isArabic
                          ? 'راجع ما تبقى عليك وخطّط لقضائه.'
                          : 'Review any missed fasts and plan to make them up.',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _PreparationCard(
                      icon: Icons.nightlight_round,
                      title: _isArabic ? 'أذكار' : 'Daily adhkar',
                      description: _isArabic
                          ? 'هيّئ ورد الصباح والمساء.'
                          : 'Prepare a steady morning and evening routine.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountdownUnit extends StatelessWidget {
  final String value;
  final String label;

  const _CountdownUnit({
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 88),
      padding: const EdgeInsets.symmetric(
        horizontal: 5,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.ivory.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: AppColors.gold.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            maxLines: 1,
            style: GoogleFonts.tajawal(
              color: AppColors.ivory,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.tajawal(
              color: AppColors.gold,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreparationCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _PreparationCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.ivory.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: AppColors.ivory.withValues(alpha: 0.12),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.gold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: AppColors.gold, size: 21),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.tajawal(
                    color: AppColors.ivory,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: GoogleFonts.tajawal(
                    color: AppColors.ivory.withValues(alpha: 0.66),
                    fontSize: 11,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowingCrescent extends StatelessWidget {
  const _GlowingCrescent();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.gold.withValues(alpha: 0.24),
            AppColors.gold.withValues(alpha: 0.08),
            Colors.transparent,
          ],
          stops: const [0.1, 0.58, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.12),
            blurRadius: 36,
            spreadRadius: 5,
          ),
        ],
      ),
      child: const Center(
        child: Icon(
          Icons.nightlight_round,
          size: 66,
          color: AppColors.gold,
          shadows: [
            Shadow(color: AppColors.gold, blurRadius: 22),
            Shadow(color: AppColors.gold, blurRadius: 42),
          ],
        ),
      ),
    );
  }
}

class _AmbientGlow extends StatelessWidget {
  final double size;
  final double opacity;

  const _AmbientGlow({
    required this.size,
    required this.opacity,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              AppColors.gold.withValues(alpha: opacity),
              Colors.transparent,
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/sakinah_v2_controller.dart';
import '../sakinah_v2_shell.dart';
import '../theme/sakinah_tokens.dart';

const String _onboardingCompletedKey = 'sakinah_onboarding_completed_v1';

class SakinahLaunchGate extends StatefulWidget {
  final SakinahV2Controller controller;
  const SakinahLaunchGate({super.key, required this.controller});

  @override
  State<SakinahLaunchGate> createState() => _SakinahLaunchGateState();
}

class _SakinahLaunchGateState extends State<SakinahLaunchGate> {
  String _phase = 'splash';
  int _introSession = 0;

  @override
  void initState() {
    super.initState();
    _prepareLaunch();
  }

  Future<void> _prepareLaunch() async {
    await widget.controller.init();
    await Future<void>.delayed(const Duration(milliseconds: 1900));
    var completed = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      completed = prefs.getBool(_onboardingCompletedKey) ?? false;
    } catch (_) {}
    if (!mounted) return;
    setState(() => _phase = completed ? 'home' : 'intro');
  }

  Future<void> _completeIntroduction() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingCompletedKey, true);
    } catch (_) {}
    if (mounted) setState(() => _phase = 'home');
  }

  Future<void> _replayIntroduction() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onboardingCompletedKey, false);
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _introSession++;
      _phase = 'intro';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == 'splash') return const SakinahAnimatedSplash();
    if (_phase == 'intro') {
      return SakinahOnboardingScreen(
        key: ValueKey(_introSession),
        languageCode: widget.controller.lang,
        onComplete: _completeIntroduction,
      );
    }
    return SakinahV2Shell(
      controller: widget.controller,
      onReplayIntroduction: _replayIntroduction,
    );
  }
}

class SakinahAnimatedSplash extends StatefulWidget {
  const SakinahAnimatedSplash({super.key});

  @override
  State<SakinahAnimatedSplash> createState() => _SakinahAnimatedSplashState();
}

class _SakinahAnimatedSplashState extends State<SakinahAnimatedSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: palette.isDark
                    ? const [Color(0xFF101A2A), Color(0xFF090D16)]
                    : const [Color(0xFFFAF7F0), Color(0xFFECE8DF)],
              ),
            ),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _motion,
              builder: (context, _) {
                final pulse = 0.94 +
                    (math.sin(_motion.value * math.pi * 2) + 1) * 0.035;
                final rotation = _motion.value * math.pi * 2;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 190,
                      height: 190,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.rotate(
                            angle: -rotation * 0.35,
                            child: Container(
                              width: 174,
                              height: 174,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: palette.accent.withValues(alpha: 0.22),
                                ),
                              ),
                            ),
                          ),
                          Transform.rotate(
                            angle: rotation,
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: palette.accent.withValues(alpha: 0.8),
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: palette.accent.withValues(alpha: 0.4),
                                      blurRadius: 15,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Transform.scale(
                            scale: pulse,
                            child: Container(
                              width: 116,
                              height: 116,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    palette.accent.withValues(alpha: 0.23),
                                    palette.accent.withValues(alpha: 0.04),
                                  ],
                                ),
                                border: Border.all(
                                  color: palette.accent.withValues(alpha: 0.35),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: palette.accent.withValues(alpha: 0.12),
                                    blurRadius: 35,
                                    spreadRadius: 4,
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                size: 48,
                                color: palette.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                    Text(
                      'سَكِينَة',
                      style: SakinahType.ui(
                        size: 34,
                        weight: FontWeight.w800,
                        color: palette.textPrimary,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      'مساحةٌ لقلبك… ونورٌ ليومك',
                      style: SakinahType.ui(
                        size: 13,
                        weight: FontWeight.w500,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 36),
                    SizedBox(
                      width: 28,
                      height: 2,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: LinearProgressIndicator(
                          backgroundColor: palette.accent.withValues(alpha: 0.12),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(palette.accent),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Positioned(
            bottom: 34,
            left: 0,
            right: 0,
            child: Text(
              'سَكِينَة',
              textAlign: TextAlign.center,
              style: SakinahType.ui(
                size: 10,
                weight: FontWeight.w600,
                color: palette.textTertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SakinahOnboardingScreen extends StatefulWidget {
  final String languageCode;
  final VoidCallback onComplete;

  const SakinahOnboardingScreen({
    super.key,
    required this.languageCode,
    required this.onComplete,
  });

  @override
  State<SakinahOnboardingScreen> createState() =>
      _SakinahOnboardingScreenState();
}

class _SakinahOnboardingScreenState extends State<SakinahOnboardingScreen> {
  late final PageController _pageController = PageController();
  int _page = 0;

  bool get _isArabic => widget.languageCode == 'ar';
  bool get _isTurkish => widget.languageCode == 'tr';

  String _text(String ar, String en, String tr) =>
      _isArabic ? ar : (_isTurkish ? tr : en);

  void _next() {
    if (_page == 0) {
      _pageController.animateToPage(
        1,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
    } else {
      widget.onComplete();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    final isLast = _page == 1;
    return Scaffold(
      backgroundColor: palette.background,
      body: SakinahBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(22, 12, 22, 8),
                child: Row(
                  children: [
                    Text(
                      'سَكِينَة',
                      style: SakinahType.ui(
                        size: 17,
                        weight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: widget.onComplete,
                      child: Text(
                        _text('تخطَّ', 'Skip', 'Atla'),
                        style: SakinahType.ui(
                          size: 13,
                          weight: FontWeight.w600,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (value) => setState(() => _page = value),
                  children: [
                    _OnboardingPage(
                      palette: palette,
                      icon: Icons.self_improvement_rounded,
                      eyebrow: _text(
                        'مرحبًا بك في سكينة',
                        'WELCOME TO SAKINAH',
                        'SAKİNA’YA HOŞ GELDİN',
                      ),
                      title: _text(
                        'عبادتك… بهدوءٍ أقرب إلى قلبك',
                        'A calmer space for your daily worship',
                        'Günlük ibadetin için huzurlu bir alan',
                      ),
                      description: _text(
                        'تجربة واحدة تجمع ما تحتاجه في يومك، بتصميم هادئ يساعدك على الحضور والاستمرار دون ازدحام.',
                        'A thoughtful companion for your day, designed to help you be present and build a gentle, lasting rhythm.',
                        'Gününüze eşlik eden, sade tasarımıyla odaklanmanıza ve güzel bir düzen kurmanıza yardımcı olan tek bir deneyim.',
                      ),
                      footer: _text(
                        'مساحةٌ لقلبك… ونورٌ ليومك',
                        'Room for your heart. Light for your day.',
                        'Kalbine alan, gününe ışık.',
                      ),
                    ),
                    _OnboardingPage(
                      palette: palette,
                      icon: Icons.menu_book_rounded,
                      eyebrow: _text(
                        'كل ما تحتاجه في مكان واحد',
                        'YOUR DAILY COMPANION',
                        'GÜNLÜK REHBERİN',
                      ),
                      title: _text(
                        'اقرأ، واظب، واكتشف',
                        'Read, reflect and keep going',
                        'Oku, tefekkür et ve devam et',
                      ),
                      description: _text(
                        'المصحف، وِردك اليومي، الأذكار، مواقيت الصلاة والقبلة… عوالم متكاملة تلتقي في تجربة سكينة.',
                        'The Mushaf, your daily wird, adhkar, prayer times and Qibla — connected in one calm experience.',
                        'Kur’an, günlük virdin, zikirler, namaz vakitleri ve kıble — hepsi tek ve huzurlu bir deneyimde.',
                      ),
                      footer: _text(
                        'ابدأ بخطوة صغيرة… وداوم عليها',
                        'Begin with one small step, then keep it.',
                        'Küçük bir adımla başla, devam et.',
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(2, (index) {
                        final selected = index == _page;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 260),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: selected ? 24 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: selected
                                ? palette.accent
                                : palette.accent.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(20),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: _next,
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: palette.isDark
                              ? const Color(0xFF101114)
                              : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                          elevation: 0,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              isLast
                                  ? _text(
                                      'ابدأ رحلتك',
                                      'Begin your journey',
                                      'Yolculuğa başla',
                                    )
                                  : _text('متابعة', 'Continue', 'Devam et'),
                              style: SakinahType.ui(
                                size: 15,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Icon(
                              _isArabic
                                  ? Icons.arrow_back_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 19,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _text(
                        'يمكنك إعادة مشاهدة التعريف من الإعدادات',
                        'You can replay this introduction in Settings',
                        'Bu tanıtımı Ayarlar’dan yeniden izleyebilirsin',
                      ),
                      textAlign: TextAlign.center,
                      style: SakinahType.ui(
                        size: 10.5,
                        color: palette.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final SakinahPalette palette;
  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;
  final String footer;

  const _OnboardingPage({
    required this.palette,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final artSize = (constraints.maxHeight * 0.43).clamp(190.0, 310.0).toDouble();
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsetsDirectional.fromSTEB(26, 8, 26, 18),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 26),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: artSize,
                  height: artSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        width: artSize * 0.92,
                        height: artSize * 0.92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              palette.accent.withValues(alpha: 0.17),
                              palette.accent.withValues(alpha: 0.025),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      Container(
                        width: artSize * 0.72,
                        height: artSize * 0.72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: palette.accent.withValues(alpha: 0.16),
                          ),
                        ),
                      ),
                      Container(
                        width: artSize * 0.48,
                        height: artSize * 0.48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.surface,
                          border: Border.all(color: palette.border),
                          boxShadow: [
                            BoxShadow(
                              color: palette.accent.withValues(alpha: 0.12),
                              blurRadius: 34,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Icon(
                          icon,
                          size: artSize * 0.2,
                          color: palette.accent,
                        ),
                      ),
                      Positioned(
                        top: artSize * 0.16,
                        right: artSize * 0.17,
                        child: Icon(
                          Icons.auto_awesome,
                          size: 19,
                          color: palette.accent.withValues(alpha: 0.8),
                        ),
                      ),
                      Positioned(
                        bottom: artSize * 0.2,
                        left: artSize * 0.13,
                        child: Icon(
                          Icons.circle,
                          size: 8,
                          color: palette.accent.withValues(alpha: 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  eyebrow,
                  textAlign: TextAlign.center,
                  style: SakinahType.ui(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: SakinahType.ui(
                    size: 25,
                    weight: FontWeight.w800,
                    color: palette.textPrimary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Text(
                    description,
                    textAlign: TextAlign.center,
                    style: SakinahType.ui(
                      size: 14,
                      color: palette.textSecondary,
                      height: 1.9,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  footer,
                  textAlign: TextAlign.center,
                  style: SakinahType.ui(
                    size: 12,
                    weight: FontWeight.w600,
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

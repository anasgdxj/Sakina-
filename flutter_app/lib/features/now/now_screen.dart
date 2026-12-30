import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';
import '../../data/quran_asset_repository.dart';
import '../../data/quran_tafsir_repository.dart';
import '../../design/sakeenah_v4_tokens.dart';
import 'now_day_repository.dart';

class NowScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final SakeenahMaterialStyle materialStyle;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenAdhkar;
  final VoidCallback onOpenMore;
  final VoidCallback onOpenSettings;
  final Future<void> Function() onOpenPrayerTimes;

  const NowScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    this.materialStyle = SakeenahMaterialStyle.glass,
    required this.onOpenQuran,
    required this.onOpenAdhkar,
    required this.onOpenMore,
    required this.onOpenSettings,
    required this.onOpenPrayerTimes,
  });

  @override
  State<NowScreen> createState() => _NowScreenState();
}

class _NowScreenState extends State<NowScreen> {
  final NowDayRepository _repository = NowDayRepository();
  NowDaySnapshot? _snapshot;
  List<OfflineAyah> _dailyVerses = const [];
  Map<int, String> _dailySurahNames = const {};
  Map<int, int> _dailySurahAyahCounts = const {};
  bool _loading = true;
  String? _error;
  int _currentLocalMinutes = 0;
  DateTime _selectedLocalDate = DateTime.now().toUtc();
  Timer? _minuteTimer;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  @override
  void initState() {
    super.initState();
    _load();
    _minuteTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted || _snapshot == null) return;
      final nextMinute = (_currentLocalMinutes + 1) % 1440;
      setState(() {
        _currentLocalMinutes = nextMinute;
        _selectedLocalDate = _selectedLocalDate.add(const Duration(minutes: 1));
      });
      if (nextMinute == 0) _load();
    });
  }

  @override
  void dispose() {
    _minuteTimer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait<dynamic>([
        _repository.load(),
        QuranAssetRepository.load().catchError((_) => <OfflineSurah>[]),
      ]);
      final result = results[0] as NowDaySnapshot;
      final surahs = results[1] as List<OfflineSurah>;
      final verses = surahs.expand((surah) => surah.ayahs).toList(growable: false);
      final names = <int, String>{
        for (final surah in surahs) surah.number: surah.nameAr,
      };
      final ayahCounts = <int, int>{
        for (final surah in surahs) surah.number: surah.ayahCount,
      };
      if (!mounted) return;
      setState(() {
        _snapshot = result;
        _dailyVerses = verses;
        _dailySurahNames = names;
        _dailySurahAyahCounts = ayahCounts;
        _currentLocalMinutes = result.currentLocalMinutes;
        _selectedLocalDate = DateTime.now()
            .toUtc()
            .add(Duration(minutes: result.utcOffsetMinutes));
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  _NextPrayer? get _nextPrayer {
    final snapshot = _snapshot;
    if (snapshot == null) return null;
    final prayers = snapshot.obligatoryPrayers;
    if (prayers.isEmpty) return null;
    for (final prayer in prayers) {
      if (prayer.minuteOfDay >= _currentLocalMinutes) {
        return _NextPrayer(
          prayer: prayer,
          minutesRemaining: prayer.minuteOfDay - _currentLocalMinutes,
          isTomorrow: false,
        );
      }
    }
    return _NextPrayer(
      prayer: prayers.first,
      minutesRemaining: 1440 - _currentLocalMinutes + prayers.first.minuteOfDay,
      isTomorrow: true,
    );
  }

  String _weekdayLabel(DateTime date) {
    const arabic = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];
    const english = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return ( _isArabic ? arabic : english)[date.weekday - 1];
  }

  String _monthLabel(DateTime date) {
    const arabic = [
      'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
      'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
    ];
    const english = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return (_isArabic ? arabic : english)[date.month - 1];
  }

  String _dateLine(DateTime date) =>
      '${_weekdayLabel(date)}، ${date.day} ${_monthLabel(date)} ${date.year}';

  String _countdownLabel(int totalMinutes) {
    final safeMinutes = totalMinutes.clamp(0, 1440);
    final hours = safeMinutes ~/ 60;
    final minutes = safeMinutes % 60;
    if (_isArabic) {
      if (hours == 0) return '$minutes دقيقة';
      return '$hours س  $minutes د';
    }
    if (hours == 0) return '$minutes min';
    return '$hours h  $minutes min';
  }

  String _sectionHeading(String text) => text;

  @override
  Widget build(BuildContext context) {
    final palette = _palette;

    if (_loading && _snapshot == null) return _loadingView();
    if (_snapshot == null) return _errorView();

    final snapshot = _snapshot!;
    final next = _nextPrayer;
    final progress = (_currentLocalMinutes / 1440).clamp(0.0, 1.0).toDouble();

    return RefreshIndicator(
      color: palette.copper,
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        slivers: [
          SliverPadding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 34),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _topLine(snapshot),
                const SizedBox(height: 25),
                _homeGreeting(snapshot),
                const SizedBox(height: 22),
                if (next != null) _nextPrayerLine(next, progress) else _dayCycle(progress),
                const SizedBox(height: 15),
                _prayerTimeline(snapshot, next?.prayer.id),
                if (!snapshot.locationIsExplicit) ...[
                  const SizedBox(height: 16),
                  _locationNote(),
                ],
                const SizedBox(height: 30),
                _quickAccess(snapshot),
                const SizedBox(height: 30),
                _sectionLabel(_isArabic ? 'وردك اليوم' : 'TODAY’S PRACTICE'),
                const SizedBox(height: 14),
                _dailyWirdLine(snapshot),
                const SizedBox(height: 24),
                _dailyVerseCard(),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _error!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: SakeenahV4Type.meta(palette).copyWith(color: palette.negative),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _homeGreeting(NowDaySnapshot snapshot) {
    final palette = _palette;
    final greeting = _currentLocalMinutes < 720
        ? (_isArabic ? 'صباحُ الخير' : 'Good morning')
        : _currentLocalMinutes < 1020
            ? (_isArabic ? 'مساءُ النشاط' : 'Good afternoon')
            : (_isArabic ? 'مساءُ السكينة' : 'Good evening');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _dateLine(_selectedLocalDate),
          style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted),
        ),
        const SizedBox(height: 7),
        Text(
          greeting,
          style: SakeenahV4Type.display(palette).copyWith(
            fontSize: 31,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (snapshot.hijriDate != null && snapshot.hijriDate!.trim().isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            snapshot.hijriDate!,
            style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
          ),
        ],
      ],
    );
  }

  Widget _quickAccess(NowDaySnapshot snapshot) {
    final palette = _palette;
    final items = [
      _HomeAction(
        icon: Icons.menu_book_rounded,
        title: _isArabic ? 'المصحف' : 'Mushaf',
        subtitle: _readingSubtitle(snapshot),
        color: palette.mineral,
        onTap: widget.onOpenQuran,
      ),
      _HomeAction(
        icon: Icons.spa_rounded,
        title: _isArabic ? 'الأذكار' : 'Adhkar',
        subtitle: _isArabic ? 'ذكر يناسب وقتك' : 'For this moment',
        color: palette.copper,
        onTap: widget.onOpenAdhkar,
      ),
      _HomeAction(
        icon: Icons.grid_view_rounded,
        title: _isArabic ? 'المزيد' : 'Explore',
        subtitle: _isArabic ? 'بقية أدوات سكينة' : 'More from Sakeenah',
        color: palette.inkMuted,
        onTap: widget.onOpenMore,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(_isArabic ? 'ابدأ من هنا' : 'QUICK ACCESS'),
        const SizedBox(height: 13),
        for (var index = 0; index < items.length; index++) ...[
          _quickAccessTile(items[index]),
          if (index != items.length - 1) const SizedBox(height: 9),
        ],
      ],
    );
  }

  Widget _quickAccessTile(_HomeAction action) {
    final palette = _palette;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: action.onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 13, 14, 13),
          decoration: BoxDecoration(
            color: palette.surfaceRaised,
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: palette.line.withValues(alpha: 0.72)),
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: action.color.withValues(alpha: palette.isDark ? 0.16 : 0.11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(action.icon, color: action.color, size: 21),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.title,
                      style: SakeenahV4Type.body(palette).copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      action.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SakeenahV4Type.meta(palette),
                    ),
                  ],
                ),
              ),
              Icon(
                _isArabic ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                color: palette.inkFaint,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topLine(NowDaySnapshot snapshot) {
    final palette = _palette;
    return Row(
      children: [
        Text(
          'سَكِينَة',
          style: TextStyle(
            fontFamily: SakeenahV4Type.arabic,
            color: palette.ink,
            fontWeight: FontWeight.w800,
            fontSize: 17,
            letterSpacing: 0.3,
          ),
        ),
        const Spacer(),
        Flexible(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Icon(Icons.place_outlined, size: 15, color: palette.inkFaint),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  snapshot.cityName,
                  overflow: TextOverflow.ellipsis,
                  style: SakeenahV4Type.meta(palette),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: _isArabic ? 'الإعدادات' : 'Settings',
          visualDensity: VisualDensity.compact,
          onPressed: widget.onOpenSettings,
          icon: Icon(Icons.tune_rounded, color: palette.inkMuted, size: 20),
        ),
      ],
    );
  }

  List<OfflineAyah> get _verseSource {
    if (_dailyVerses.isNotEmpty) return _dailyVerses;
    return SakeenahOfflineCorpus.coreSurahs
        .expand((surah) => surah.ayahs)
        .toList(growable: false);
  }

  OfflineAyah get _verseOfTheDay {
    final verses = _verseSource;
    final localToday = DateTime.now();
    final dayIndex = localToday
            .difference(DateTime(2020, 1, 1))
            .inDays
            .remainder(verses.length);
    return verses[dayIndex];
  }

  String _verseSurahName(OfflineAyah verse) {
    return _dailySurahNames[verse.surahNumber] ??
        SakeenahOfflineCorpus.coreSurahs
            .firstWhere((surah) => surah.number == verse.surahNumber,
                orElse: () => SakeenahOfflineCorpus.coreSurahs.first)
            .nameAr;
  }

  Widget _surfaceCard({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(18),
    double radius = 20,
  }) {
    final palette = _palette;
    final isGlass = palette.isGlass;
    final shape = BorderRadius.circular(radius);
    final surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isGlass ? null : palette.surfaceRaised,
        gradient: isGlass
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  palette.surfaceRaised.withValues(alpha: 0.94),
                  palette.surfaceRaised.withValues(alpha: 0.76),
                ],
              )
            : null,
        borderRadius: shape,
        border: Border.all(
          color: isGlass ? Colors.white.withValues(alpha: 0.72) : palette.line,
          width: 1,
        ),
        boxShadow: isGlass
            ? [
                BoxShadow(
                  color: palette.ink.withValues(alpha: 0.05),
                  blurRadius: 22,
                  offset: const Offset(0, 7),
                ),
              ]
            : palette.isDark
                ? const []
                : [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.035),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ],
      ),
      child: child,
    );
    if (!isGlass) return surface;
    return ClipRRect(
      borderRadius: shape,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
        child: surface,
      ),
    );
  }

  Widget _continueReadingCard(NowDaySnapshot snapshot) {
    final palette = _palette;
    return _surfaceCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: widget.onOpenQuran,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 16, 18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: palette.copperSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.menu_book_rounded, color: palette.copper, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isArabic ? 'تابع القراءة' : 'Continue reading',
                      style: SakeenahV4Type.section(palette).copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _readingSubtitle(snapshot),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SakeenahV4Type.meta(palette),
                    ),
                  ],
                ),
              ),
              Icon(
                _isArabic ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                color: palette.copper,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dailyVerseCard() {
    final palette = _palette;
    final verse = _verseOfTheDay;
    final surahName = _verseSurahName(verse);
    return _surfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_outlined, size: 17, color: palette.copper),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _isArabic ? 'آية اليوم' : 'Verse of the day',
                  style: SakeenahV4Type.section(palette).copyWith(fontSize: 16),
                ),
              ),
              Text(
                surahName + ' · ' + verse.ayahNumber.toString(),
                style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              verse.uthmaniText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: SakeenahV4Type.quran,
                color: palette.ink,
                fontSize: 24,
                height: 2.15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 13),
          Divider(height: 1, color: palette.line),
          const SizedBox(height: 7),
          Row(
            children: [
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: verse.uthmaniText));
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_isArabic ? 'نُسخت الآية' : 'Verse copied'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(_isArabic ? 'نسخ' : 'Copy'),
                style: TextButton.styleFrom(
                  foregroundColor: palette.inkMuted,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showLocalTafsir(verse, surahName),
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: Text(_isArabic ? 'التفسير الميسر' : 'Tafsir'),
                style: TextButton.styleFrom(
                  foregroundColor: palette.copper,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showLocalTafsir(OfflineAyah verse, String surahName) {
    final palette = _palette;
    final fallbackSurah = SakeenahOfflineCorpus.coreSurahs.firstWhere(
      (surah) => surah.number == verse.surahNumber,
      orElse: () => SakeenahOfflineCorpus.coreSurahs.first,
    );
    final tafsirFuture = QuranTafsirRepository.instance.loadAyahTafsir(
      surahNumber: verse.surahNumber,
      ayahNumber: verse.ayahNumber,
      expectedAyahCount: _dailySurahAyahCounts[verse.surahNumber] ??
          fallbackSurah.ayahCount,
    );
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surfaceRaised,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            22,
            4,
            22,
            22 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isArabic ? 'التفسير الميسر' : 'Concise Tafsir',
                  style: SakeenahV4Type.section(palette),
                ),
                const SizedBox(height: 5),
                Text(
                  surahName + ' · ' + verse.ayahNumber.toString(),
                  style: SakeenahV4Type.meta(palette),
                ),
                const SizedBox(height: 16),
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    verse.uthmaniText,
                    textAlign: TextAlign.center,
                    style: SakeenahV4Type.quranText(palette),
                  ),
                ),
                const SizedBox(height: 18),
                FutureBuilder<QuranTafsirEntry?>(
                  future: tafsirFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: palette.copper,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _isArabic ? 'جارٍ تحميل التفسير…' : 'Loading tafsir…',
                              style: SakeenahV4Type.meta(palette),
                            ),
                          ],
                        ),
                      );
                    }

                    final entry = snapshot.data;
                    if (snapshot.hasError || entry == null || entry.text.trim().isEmpty) {
                      return Text(
                        _isArabic
                            ? 'التفسير غير متاح حالياً. إذا سبق تحميله فسيظهر دون اتصال.'
                            : 'Tafsir is unavailable right now. Previously cached entries remain available offline.',
                        textAlign: TextAlign.start,
                        style: SakeenahV4Type.body(palette).copyWith(
                          color: palette.inkMuted,
                          height: 1.9,
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          entry.text,
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.start,
                          style: SakeenahV4Type.body(palette).copyWith(
                            fontSize: 15,
                            height: 1.9,
                          ),
                        ),
                        if (entry.footnotes.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            entry.footnotes,
                            textDirection: TextDirection.rtl,
                            style: SakeenahV4Type.meta(palette),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          QuranTafsirRepository.sourceName,
                          style: SakeenahV4Type.meta(palette).copyWith(
                            color: palette.copper,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateHeader(NowDaySnapshot snapshot) {
    final palette = _palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _dateLine(_selectedLocalDate),
          style: SakeenahV4Type.meta(palette).copyWith(color: palette.copper),
        ),
        const SizedBox(height: 8),
        Text(
          _isArabic ? 'اليوم، على مهل' : 'Today, in its own rhythm',
          style: SakeenahV4Type.display(palette).copyWith(fontSize: 32),
        ),
        if (snapshot.hijriDate != null && snapshot.hijriDate!.trim().isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(snapshot.hijriDate!, style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted)),
        ],
      ],
    );
  }

  Widget _dayCycle(double progress) {
    final palette = _palette;
    final phase = progress < 0.25
        ? (_isArabic ? 'بداية النهار' : 'Early day')
        : progress < 0.5
            ? (_isArabic ? 'منتصف النهار' : 'Midday')
            : progress < 0.75
                ? (_isArabic ? 'امتداد النهار' : 'Afternoon')
                : (_isArabic ? 'آخر النهار' : 'Late day');

    return SizedBox(
      height: 84,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _DayCyclePainter(
                progress: progress,
                track: palette.line,
                active: palette.mineral,
                marker: palette.copper,
              ),
            ),
          ),
          Positioned(
            bottom: 2,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  phase,
                  style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  '${(progress * 100).round()}%',
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _nextPrayerLine(_NextPrayer next, double progress) {
    final palette = _palette;
    final isGlass = palette.isGlass;
    final radius = BorderRadius.circular(25);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      child: SakeenahGlassBlur(
        key: ValueKey<String>('next-${next.prayer.id}-$isGlass'),
        enabled: isGlass,
        borderRadius: radius,
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 18),
          decoration: BoxDecoration(
            color: isGlass
                ? null
                : palette.isDark
                    ? palette.surfaceRaised
                    : const Color(0xFFF7F4EE),
            gradient: isGlass
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      palette.surfaceRaised.withValues(alpha: 0.94),
                      palette.surfaceRaised.withValues(alpha: 0.76),
                    ],
                  )
                : null,
            borderRadius: radius,
            border: Border.all(
              color: isGlass ? Colors.white.withValues(alpha: 0.72) : palette.line,
              width: 1,
            ),
            boxShadow: isGlass
                ? [
                    BoxShadow(
                      color: palette.ink.withValues(alpha: 0.05),
                      blurRadius: 22,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : palette.isDark
                    ? const []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.035),
                          blurRadius: 12,
                          offset: const Offset(0, 2),
                        ),
                      ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 84, child: _dayCycle(progress)),
              const SizedBox(height: 3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isArabic ? 'الصلاة التالية' : 'NEXT PRAYER',
                          style: SakeenahV4Type.meta(palette).copyWith(
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          next.prayer.nameArabic,
                          style: SakeenahV4Type.display(palette).copyWith(fontSize: 29),
                        ),
                        Text(
                          next.isTomorrow
                              ? (_isArabic ? 'غداً' : 'Tomorrow')
                              : (_isArabic ? 'متبقي' : 'In'),
                          style: SakeenahV4Type.meta(palette),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        next.prayer.formattedTime,
                        style: TextStyle(
                          color: palette.copper,
                          fontSize: 27,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _countdownLabel(next.minutesRemaining),
                        style: SakeenahV4Type.meta(palette).copyWith(
                          color: palette.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _prayerTimeline(NowDaySnapshot snapshot, String? nextPrayerId) {
    final palette = _palette;
    final prayers = snapshot.obligatoryPrayers;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < prayers.length; index++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 3,
                  margin: const EdgeInsetsDirectional.only(end: 7),
                  decoration: BoxDecoration(
                    color: prayers[index].id == nextPrayerId ? palette.copper : palette.line,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  _isArabic ? prayers[index].nameArabic : prayers[index].nameEnglish,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SakeenahV4Type.meta(palette).copyWith(
                    color: prayers[index].id == nextPrayerId ? palette.copper : palette.inkMuted,
                    fontWeight: prayers[index].id == nextPrayerId ? FontWeight.w800 : FontWeight.w500,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  prayers[index].formattedTime,
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (index != prayers.length - 1) const SizedBox(width: 2),
        ],
      ],
    );
  }

  Widget _dailyWirdLine(NowDaySnapshot snapshot) {
    final palette = _palette;
    final pageProgress = snapshot.pagesReadToday / 604;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                _isArabic ? 'ورد القرآن' : 'Quran wird',
                style: SakeenahV4Type.section(palette).copyWith(fontSize: 17),
              ),
            ),
            Text(
              '${snapshot.pagesReadToday} / 604  ·  ${(pageProgress * 100).toStringAsFixed(1)}%',
              style: TextStyle(
                color: palette.copper,
                fontWeight: FontWeight.w800,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            minHeight: 4,
            value: pageProgress,
            backgroundColor: palette.line,
            color: palette.copper,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _isArabic
              ? 'صفحات اليوم من إجمالي المصحف · تابع من موضعك المحفوظ أدناه'
              : 'Pages read today out of the full Mushaf · resume from your saved place below',
          style: SakeenahV4Type.meta(palette),
        ),
      ],
    );
  }

  Widget _actionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    final palette = _palette;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: Icon(icon, size: 21, color: accent),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SakeenahV4Type.body(palette).copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: SakeenahV4Type.meta(palette)),
                ],
              ),
            ),
            Icon(
              _isArabic ? Icons.arrow_back_ios_new_rounded : Icons.arrow_forward_ios_rounded,
              size: 15,
              color: palette.inkFaint,
            ),
          ],
        ),
      ),
    );
  }

  Widget _locationNote() {
    final palette = _palette;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
      decoration: BoxDecoration(
        border: BorderDirectional(
          start: BorderSide(color: palette.copper, width: 2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.location_on_outlined,
            color: palette.copper,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isArabic ? 'اضبط موقعك' : 'Set your location',
                  style: SakeenahV4Type.meta(palette).copyWith(
                    color: palette.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _isArabic
                      ? 'هذه مواقيت مرجعية لمكة المكرمة. اختر مدينتك لضبطها بدقة.'
                      : 'These are reference times for Makkah. Set your city for accurate local times.',
                  style: SakeenahV4Type.meta(palette).copyWith(
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            key: const ValueKey('now_location_setup'),
            onPressed: () async {
              await widget.onOpenPrayerTimes();
              if (mounted) await _load();
            },
            style: TextButton.styleFrom(
              foregroundColor: palette.copper,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 8, 6),
            ),
            child: Text(_isArabic ? 'ضبط الموقع' : 'Set location'),
          ),
        ],
      ),
    );
  }

  Widget _divider({double indent = 0}) => Divider(
        height: 1,
        thickness: 1,
        indent: indent,
        color: _palette.line,
      );

  Widget _sectionLabel(String label) => Text(
        label,
        style: SakeenahV4Type.meta(_palette).copyWith(
          color: _palette.mineral,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      );

  String _readingSubtitle(NowDaySnapshot snapshot) {
    final surah = snapshot.lastReadSurah;
    final ayah = snapshot.lastReadAyah;
    if (surah == null || ayah == null) {
      return _isArabic ? 'افتح المصحف من حيث تحب' : 'Open the Mushaf and begin anywhere';
    }
    return _isArabic
        ? 'موضعك المحفوظ: السورة $surah · الآية $ayah'
        : 'Saved position: Surah $surah · Ayah $ayah';
  }

  Widget _loadingView() {
    final palette = _palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('سَكِينَة', style: SakeenahV4Type.display(palette)),
            const SizedBox(height: 16),
            SizedBox(
              width: 44,
              child: LinearProgressIndicator(
                minHeight: 2,
                backgroundColor: palette.line,
                color: palette.copper,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              _isArabic ? 'نرتّب إيقاع يومك' : 'Finding the rhythm of your day',
              style: SakeenahV4Type.meta(palette),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
    final palette = _palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule_outlined, size: 34, color: palette.copper),
            const SizedBox(height: 14),
            Text(
              _isArabic ? 'تعذّر حساب المواقيت' : 'Prayer times are unavailable',
              style: SakeenahV4Type.section(palette),
            ),
            const SizedBox(height: 8),
            Text(
              _isArabic
                  ? 'تحقق من إعداد المدينة والمنطقة الزمنية ثم حاول مجدداً.'
                  : 'Check the saved city and time zone, then try again.',
              textAlign: TextAlign.center,
              style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
            ),
            const SizedBox(height: 18),
            TextButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(_isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeAction {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _HomeAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
}

class _NextPrayer {
  final SakeenahPrayerMoment prayer;
  final int minutesRemaining;
  final bool isTomorrow;

  const _NextPrayer({
    required this.prayer,
    required this.minutesRemaining,
    required this.isTomorrow,
  });
}

class _DayCyclePainter extends CustomPainter {
  final double progress;
  final Color track;
  final Color active;
  final Color marker;

  const _DayCyclePainter({
    required this.progress,
    required this.track,
    required this.active,
    required this.marker,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.92);
    final radiusX = size.width * 0.43;
    final radiusY = size.height * 0.84;
    final rect = Rect.fromCenter(
      center: center,
      width: radiusX * 2,
      height: radiusY * 2,
    );
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final activePaint = Paint()
      ..color = active
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, math.pi, math.pi, false, trackPaint);
    canvas.drawArc(rect, math.pi, math.pi * progress.clamp(0.0, 1.0).toDouble(), false, activePaint);

    final angle = math.pi + math.pi * progress.clamp(0.0, 1.0).toDouble();
    final position = Offset(
      center.dx + radiusX * math.cos(angle),
      center.dy + radiusY * math.sin(angle),
    );
    canvas.drawCircle(position, 12, Paint()..color = marker.withValues(alpha: 0.12));
    canvas.drawCircle(position, 5, Paint()..color = marker);

    for (final mark in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final markAngle = math.pi + math.pi * mark;
      final point = Offset(
        center.dx + radiusX * math.cos(markAngle),
        center.dy + radiusY * math.sin(markAngle),
      );
      canvas.drawCircle(
        point,
        2.3,
        Paint()..color = mark <= progress ? active : track,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DayCyclePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.track != track ||
      oldDelegate.active != active ||
      oldDelegate.marker != marker;
}

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/theme/sakeenah_theme.dart';
import '../../design/sakeenah_v4_tokens.dart';
import '../../ui/widgets/sanctuary_dock_clearance.dart';
import 'now_day_repository.dart';

class NowScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final SakeenahMaterialStyle materialStyle;
  final SakeenahThemeMode themeMode;
  final ValueChanged<SakeenahThemeMode>? onThemeModeChanged;
  final ValueChanged<SakeenahMaterialStyle>? onMaterialStyleChanged;
  final int refreshToken;
  final VoidCallback onOpenQuran;
  final VoidCallback onOpenAdhkar;
  final VoidCallback onOpenSettings;
  final Future<void> Function() onOpenPrayerTimes;

  const NowScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    this.materialStyle = SakeenahMaterialStyle.glass,
    this.themeMode = SakeenahThemeMode.clayLight,
    this.onThemeModeChanged,
    this.onMaterialStyleChanged,
    this.refreshToken = 0,
    required this.onOpenQuran,
    required this.onOpenAdhkar,
    required this.onOpenSettings,
    required this.onOpenPrayerTimes,
  });

  @override
  State<NowScreen> createState() => _NowScreenState();
}

class _NowScreenState extends State<NowScreen> {
  final NowDayRepository _repository = NowDayRepository();
  NowDaySnapshot? _snapshot;
  bool _loading = true;
  String? _error;
  int _currentLocalMinutes = 0;
  DateTime _selectedLocalDate = DateTime.now().toUtc();
  Timer? _minuteTimer;

  bool get _isArabic => widget.isArabic;
  SakeenahMaterialStyle get _materialStyle => widget.materialStyle;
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
  void didUpdateWidget(covariant NowScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _load();
    }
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
      final result = await _repository.load();
      if (!mounted) return;
      setState(() {
        _snapshot = result;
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

    if (_loading && _snapshot == null) {
      return _loadingView();
    }
    if (_snapshot == null) {
      return _errorView();
    }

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
            padding: EdgeInsetsDirectional.fromSTEB(
              22,
              14,
              22,
              sanctuaryDockBottomPadding(context, extra: 104.0),
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _topLine(snapshot),
                const SizedBox(height: 14),
                _appearanceDock(),
                const SizedBox(height: 22),
                _dateHeader(snapshot),
                if (!snapshot.locationIsExplicit) ...[
                  const SizedBox(height: 14),
                  _locationNote(),
                ],
                const SizedBox(height: 20),
                _dayCycle(progress),
                const SizedBox(height: 16),
                if (next != null) _nextPrayerLine(next),
                const SizedBox(height: 30),
                _prayerTimeline(snapshot, next?.prayer.id),
                const SizedBox(height: 26),
                _divider(),
                const SizedBox(height: 23),
                _sectionLabel(_sectionHeading(_isArabic ? 'مساحتك اليوم' : 'Your day')),
                const SizedBox(height: 14),
                _dailyWirdLine(snapshot),
                const SizedBox(height: 18),
                _divider(),
                const SizedBox(height: 22),
                _sectionLabel(_isArabic ? 'حين تحتاجها' : 'Close at hand'),
                const SizedBox(height: 5),
                _actionRow(
                  icon: Icons.menu_book_rounded,
                  title: _isArabic ? 'تابع من موضع قراءتك' : 'Continue your reading',
                  subtitle: _readingSubtitle(snapshot),
                  accent: palette.mineral,
                  onTap: widget.onOpenQuran,
                ),
                _divider(indent: 52),
                _actionRow(
                  icon: Icons.spa_outlined,
                  title: _isArabic ? 'أذكار تناسب هذا الوقت' : 'Adhkar for this moment',
                  subtitle: _currentLocalMinutes < 10 * 60
                      ? (_isArabic ? 'أذكار الصباح وما بعد الصلاة' : 'Morning and post-prayer remembrance')
                      : (_isArabic ? 'أذكار المساء والسكينة' : 'Evening remembrance and calm'),
                  accent: palette.copper,
                  onTap: widget.onOpenAdhkar,
                ),
                const SizedBox(height: 25),
                if (_error != null) ...[
                  const SizedBox(height: 12),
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
        Icon(Icons.place_outlined, size: 15, color: palette.inkFaint),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            snapshot.cityName,
            overflow: TextOverflow.ellipsis,
            style: SakeenahV4Type.meta(palette),
          ),
        ),
        const SizedBox(width: 10),
        IconButton(
          tooltip: _isArabic ? 'تحديث المواقيت' : 'Refresh prayer times',
          visualDensity: VisualDensity.compact,
          onPressed: _loading ? null : _load,
          icon: Icon(Icons.refresh_rounded, color: palette.inkMuted, size: 19),
        ),
        PopupMenuButton<String>(
          tooltip: _isArabic ? 'تخصيص المظهر' : 'Appearance',
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(10, 7, 9, 7),
            decoration: BoxDecoration(
              color: palette.surfaceRaised,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.line.withValues(alpha: 0.9)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.palette_outlined, color: palette.copper, size: 17),
                const SizedBox(width: 6),
                Text(
                  _isArabic
                      ? (widget.themeMode == SakeenahThemeMode.system
                          ? 'تلقائي'
                          : widget.themeMode == SakeenahThemeMode.obsidianNight
                              ? 'ليلي'
                              : 'نهاري')
                      : (widget.themeMode == SakeenahThemeMode.system
                          ? 'Auto'
                          : widget.themeMode == SakeenahThemeMode.obsidianNight
                              ? 'Night'
                              : 'Day'),
                  style: TextStyle(
                    color: palette.ink,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 3),
                Icon(Icons.expand_more_rounded, color: palette.inkMuted, size: 16),
              ],
            ),
          ),
          onSelected: (value) {
            switch (value) {
              case 'theme:paper':
                widget.onThemeModeChanged?.call(SakeenahThemeMode.clayLight);
                break;
              case 'theme:charcoal':
                widget.onThemeModeChanged?.call(SakeenahThemeMode.obsidianNight);
                break;
              case 'theme:sage':
                widget.onThemeModeChanged?.call(SakeenahThemeMode.system);
                break;
              case 'material:glass':
                widget.onMaterialStyleChanged?.call(SakeenahMaterialStyle.glass);
                break;
              case 'material:flat':
                widget.onMaterialStyleChanged?.call(SakeenahMaterialStyle.flat);
                break;
              case 'settings':
                widget.onOpenSettings();
                break;
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem<String>(
              enabled: false,
              child: Text(_isArabic ? 'المظهر' : 'Theme'),
            ),
            PopupMenuItem<String>(
              value: 'theme:paper',
              child: _appearanceChoice(
                Icons.light_mode_outlined,
                _isArabic ? 'ورقي دافئ' : 'Warm paper',
                widget.themeMode == SakeenahThemeMode.clayLight,
              ),
            ),
            PopupMenuItem<String>(
              value: 'theme:charcoal',
              child: _appearanceChoice(
                Icons.dark_mode_outlined,
                _isArabic ? 'فحمي دافئ' : 'Warm charcoal',
                widget.themeMode == SakeenahThemeMode.obsidianNight,
              ),
            ),
            PopupMenuItem<String>(
              value: 'theme:sage',
              child: _appearanceChoice(
                Icons.auto_awesome_rounded,
                _isArabic ? 'تلقائي حسب الوقت' : 'Automatic by time',
                widget.themeMode == SakeenahThemeMode.system,
              ),
            ),
            const PopupMenuDivider(),
            PopupMenuItem<String>(
              value: 'settings',
              child: Row(
                children: [
                  const Icon(Icons.tune_rounded, size: 18),
                  const SizedBox(width: 10),
                  Text(_isArabic ? 'كل الإعدادات' : 'All settings'),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _appearanceDock() {
    final palette = _palette;
    Widget choice({
      required SakeenahMaterialStyle style,
      required String label,
      required IconData icon,
    }) {
      final selected = widget.materialStyle == style;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: widget.onMaterialStyleChanged == null
                ? null
                : () => widget.onMaterialStyleChanged!(style),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? palette.copper.withValues(alpha: 0.16) : Colors.transparent,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: selected ? palette.copper.withValues(alpha: 0.62) : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 17, color: selected ? palette.copper : palette.inkMuted),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? palette.ink : palette.inkMuted,
                        fontSize: 12,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: 5),
                    Icon(Icons.check_circle_rounded, size: 14, color: palette.copper),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: palette.line.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 9, end: 7),
            child: Icon(Icons.layers_rounded, size: 17, color: palette.inkFaint),
          ),
          Text(
            _isArabic ? 'الواجهة' : 'Surface',
            style: SakeenahV4Type.meta(palette).copyWith(
              color: palette.inkMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                choice(
                  style: SakeenahMaterialStyle.glass,
                  label: _isArabic ? 'زجاجي' : 'Glass',
                  icon: Icons.blur_on_rounded,
                ),
                const SizedBox(width: 4),
                choice(
                  style: SakeenahMaterialStyle.flat,
                  label: _isArabic ? 'مسطح' : 'Flat',
                  icon: Icons.layers_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _appearanceChoice(IconData icon, String label, bool selected) {
    return Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(label)),
        if (selected) const Icon(Icons.check_rounded, size: 17),
      ],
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
      height: 128,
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

  Widget _nextPrayerLine(_NextPrayer next) {
    final palette = _palette;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeInOutCubic,
      switchOutCurve: Curves.easeInOutCubic,
      child: ClipRRect(
      key: ValueKey(_materialStyle),
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: _materialStyle == SakeenahMaterialStyle.glass ? 20 : 0,
          sigmaY: _materialStyle == SakeenahMaterialStyle.glass ? 20 : 0,
        ),
        child: Container(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 18),
          decoration: BoxDecoration(
            color: _materialStyle == SakeenahMaterialStyle.flat ? palette.surfaceRaised : null,
            gradient: _materialStyle == SakeenahMaterialStyle.glass
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.surfaceRaised.withValues(alpha: 0.94),
                      palette.surfaceRaised.withValues(alpha: 0.76),
                    ],
                  )
                : null,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: palette.line.withValues(alpha: 0.9)),
            boxShadow: _materialStyle == SakeenahMaterialStyle.glass
                ? [BoxShadow(color: palette.ink.withValues(alpha: 0.06), blurRadius: 22, offset: const Offset(0, 8))]
                : const [],
          ),
          child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isArabic ? 'الصلاة التالية' : 'NEXT PRAYER',
                style: SakeenahV4Type.meta(palette).copyWith(letterSpacing: 0.7),
              ),
              const SizedBox(height: 3),
              Text(
                next.prayer.nameArabic,
                style: SakeenahV4Type.display(palette).copyWith(fontSize: 31),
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
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted),
            ),
          ],
        ),
      ],
          ),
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

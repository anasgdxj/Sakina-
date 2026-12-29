import 'dart:async';

import 'package:flutter/material.dart';

import '../../design/sakeenah_v4_tokens.dart';
import '../now/now_day_repository.dart';
import 'ramadan_progress_store.dart';

class RamadanTodayScreen extends StatefulWidget {
  final DateTime ramadanStartDate;
  final SakeenahV4Palette palette;
  final bool isArabic;
  final Future<NowDaySnapshot> Function() loadPrayerSnapshot;
  final VoidCallback onOpenPrayer;
  final DateTime Function() clock;

  const RamadanTodayScreen({
    super.key,
    required this.ramadanStartDate,
    required this.palette,
    required this.isArabic,
    required this.loadPrayerSnapshot,
    required this.onOpenPrayer,
    this.clock = DateTime.now,
  });

  @override
  State<RamadanTodayScreen> createState() => _RamadanTodayScreenState();
}

class _RamadanTodayScreenState extends State<RamadanTodayScreen> {
  final RamadanProgressStore _store = RamadanProgressStore();
  final Map<String, Set<String>> _tasksByDate = {};
  NowDaySnapshot? _snapshot;
  Timer? _timer;
  bool _loadingTasks = true;
  bool _loadingPrayerTimes = true;
  bool _saving = false;
  String? _prayerError;

  SakeenahV4Palette get _palette => widget.palette;
  bool get _isArabic => widget.isArabic;

  DateTime get _wallNow {
    final now = widget.clock();
    final offset = _snapshot?.utcOffsetMinutes;
    return offset == null ? now : now.toUtc().add(Duration(minutes: offset));
  }

  String get _todayKey => RamadanProgressStore.dateKey(_wallNow);

  Set<String> get _todayTasks =>
      Set<String>.from(_tasksByDate[_todayKey] ?? const <String>{});

  @override
  void initState() {
    super.initState();
    unawaited(_loadTasks());
    unawaited(_loadPrayerTimes());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (_wallNow.second == 0) unawaited(_loadPrayerTimes());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    final values = await _store.loadAll();
    if (!mounted) return;
    setState(() {
      _tasksByDate
        ..clear()
        ..addAll(values);
      _loadingTasks = false;
    });
  }

  Future<void> _loadPrayerTimes() async {
    if (mounted && _snapshot == null) {
      setState(() => _loadingPrayerTimes = true);
    }
    try {
      final value = await widget.loadPrayerSnapshot();
      if (!mounted) return;
      setState(() {
        _snapshot = value;
        _loadingPrayerTimes = false;
        _prayerError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingPrayerTimes = false;
        _prayerError = _isArabic
            ? 'تعذّر تحميل مواقيت الصلاة. افتح قسم الصلاة لمراجعة المدينة والإعدادات.'
            : 'Prayer times could not be loaded. Open Prayer to review your city and settings.';
      });
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_loadTasks(), _loadPrayerTimes()]);
  }

  Future<void> _toggleTask(String taskId) async {
    if (_saving || !RamadanProgressStore.taskIds.contains(taskId)) return;
    final date = _wallNow;
    final key = RamadanProgressStore.dateKey(date);
    final previous = Set<String>.from(_tasksByDate[key] ?? const <String>{});
    final next = Set<String>.from(previous);
    if (!next.add(taskId)) next.remove(taskId);

    setState(() {
      _saving = true;
      _tasksByDate[key] = next;
    });

    try {
      await _store.saveForDate(date, next);
    } catch (_) {
      if (!mounted) return;
      setState(() => _tasksByDate[key] = previous);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(_isArabic
              ? 'تعذّر حفظ الإنجاز. حاول مرة أخرى.'
              : 'Could not save progress. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  DateTime get _weekStart {
    final date = DateTime(_wallNow.year, _wallNow.month, _wallNow.day);
    return date.subtract(Duration(days: date.weekday - DateTime.monday));
  }

  int get _weeklyCompletedTasks {
    var count = 0;
    for (var day = 0; day < 7; day++) {
      final date = _weekStart.add(Duration(days: day));
      count += _tasksByDate[RamadanProgressStore.dateKey(date)]?.length ?? 0;
    }
    return count;
  }

  Set<String> get _completedDateKeys => _tasksByDate.entries
      .where((entry) => entry.value.isNotEmpty)
      .map((entry) => entry.key)
      .toSet();

  RamadanStreakSummary get _streak => RamadanStreakSummary.calculate(
        today: _wallNow,
        completedDateKeys: _completedDateKeys,
      );

  int? get _ramadanDayNumber {
    final now = _wallNow;
    final start = widget.ramadanStartDate;
    final startDay = DateTime(start.year, start.month, start.day);
    final currentDay = DateTime(now.year, now.month, now.day);
    final day = currentDay.difference(startDay).inDays + 1;
    return day >= 1 && day <= 30 ? day : null;
  }

  _RamadanAdhanCountdown? get _nextAdhan {
    final snapshot = _snapshot;
    if (snapshot == null) return null;

    SakeenahPrayerMoment? fajr;
    SakeenahPrayerMoment? maghrib;
    for (final prayer in snapshot.prayers) {
      if (prayer.id == 'FAJR') fajr = prayer;
      if (prayer.id == 'MAGHRIB') maghrib = prayer;
    }
    if (fajr == null || maghrib == null) return null;

    final now = _wallNow;
    final nowSeconds = now.hour * 3600 + now.minute * 60 + now.second;
    final fajrSeconds = fajr.minuteOfDay * 60;
    final maghribSeconds = maghrib.minuteOfDay * 60;

    late final int targetSeconds;
    late final String title;
    late final String prayerName;
    if (nowSeconds < fajrSeconds) {
      targetSeconds = fajrSeconds;
      title = _isArabic ? 'حتى الإمساك' : 'Until Fajr';
      prayerName = _isArabic ? 'الفجر' : 'Fajr';
    } else if (nowSeconds < maghribSeconds) {
      targetSeconds = maghribSeconds;
      title = _isArabic ? 'حتى الإفطار' : 'Until Iftar';
      prayerName = _isArabic ? 'المغرب' : 'Maghrib';
    } else {
      targetSeconds = fajrSeconds + Duration.secondsPerDay;
      title = _isArabic ? 'حتى الإمساك' : 'Until Fajr';
      prayerName = _isArabic ? 'الفجر' : 'Fajr';
    }

    final remaining = (targetSeconds - nowSeconds).clamp(0, 86400);
    return _RamadanAdhanCountdown(
      title: title,
      prayerName: prayerName,
      hours: remaining ~/ 3600,
      minutes: (remaining % 3600) ~/ 60,
      seconds: remaining % 60,
    );
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');

  String _localizeDigits(String value) {
    if (!_isArabic) return value;
    const western = '0123456789';
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    return value.split('').map((character) {
      final index = western.indexOf(character);
      return index < 0 ? character : eastern[index];
    }).join();
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final dayNumber = _ramadanDayNumber;
    final progress = (_weeklyCompletedTasks / 28).clamp(0.0, 1.0).toDouble();
    final graceUsed = _streak.graceUsedThisWeek(_wallNow);

    return RefreshIndicator(
      color: palette.copper,
      onRefresh: _refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _header(),
                const SizedBox(height: 20),
                _mainCard(dayNumber),
                const SizedBox(height: 25),
                _sectionHeading(
                  _isArabic ? 'نية اليوم' : 'Today’s intentions',
                  _isArabic ? 'أربع خطوات صغيرة تكفي' : 'Four gentle daily steps',
                ),
                const SizedBox(height: 12),
                _dailyTasks(),
                const SizedBox(height: 26),
                _sectionHeading(
                  _isArabic ? 'استمرار بلا ضغط' : 'Consistency, gently',
                  _isArabic
                      ? 'التقدم يُقاس بالاستمرار لا بالكمال'
                      : 'Progress is about returning, not perfection',
                ),
                const SizedBox(height: 12),
                _weeklyProgressCard(progress, graceUsed),
                if (_prayerError != null) ...[
                  const SizedBox(height: 18),
                  _prayerErrorCard(),
                ],
                if (_loadingTasks || _loadingPrayerTimes) ...[
                  const SizedBox(height: 14),
                  Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: palette.copper,
                      ),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    final palette = _palette;
    final now = _wallNow;
    final dateLabel = _isArabic
        ? 'اليوم ' + now.day.toString() + '/' + now.month.toString()
        : now.month.toString() + '/' + now.day.toString() + '/' + now.year.toString();

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'سَكِينَة',
                style: TextStyle(
                  fontFamily: SakeenahV4Type.arabic,
                  color: palette.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 3),
              Text(dateLabel, style: SakeenahV4Type.meta(palette)),
            ],
          ),
        ),
        IconButton(
          tooltip: _isArabic ? 'تحديث بيانات اليوم' : 'Refresh today',
          onPressed: _refresh,
          icon: Icon(Icons.refresh_rounded, color: palette.inkMuted),
        ),
      ],
    );
  }

  Widget _mainCard(int? dayNumber) {
    final palette = _palette;
    final countdown = _nextAdhan;
    final timerText = countdown == null
        ? '—'
        : [
            _twoDigits(countdown.hours),
            _twoDigits(countdown.minutes),
            _twoDigits(countdown.seconds),
          ].map(_localizeDigits).join(' : ');

    final dayLabel = dayNumber == null
        ? (_isArabic ? 'رمضان مبارك' : 'Ramadan Mubarak')
        : (_isArabic
            ? 'اليوم ' + _localizeDigits(dayNumber.toString())
            : 'DAY ' + dayNumber.toString());
    final headline = dayNumber == null
        ? (_isArabic ? 'تقبّل الله طاعتكم' : 'May your worship be accepted')
        : (_isArabic
            ? 'اليوم ' + _localizeDigits(dayNumber.toString()) + ' من رمضان'
            : 'Day ' + dayNumber.toString() + ' of Ramadan');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: palette.isDark
              ? [const Color(0xFF34433D), const Color(0xFF1B2524)]
              : [const Color(0xFF6C6756), const Color(0xFF373D3A)],
        ),
        boxShadow: [
          BoxShadow(
            color: palette.ink.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.nights_stay_rounded,
                  color: Color(0xFFE6D2A9), size: 22),
              const SizedBox(width: 8),
              Text(
                _isArabic ? 'شهر السكينة' : 'The month of Sakeenah',
                style: SakeenahV4Type.meta(palette).copyWith(
                  color: Colors.white.withValues(alpha: 0.76),
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Text(
                dayLabel,
                style: const TextStyle(
                  color: Color(0xFFF2D8A4),
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            headline,
            style: TextStyle(
              fontFamily: SakeenahV4Type.arabic,
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 19),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withValues(alpha: 0.13)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        countdown?.title ??
                            (_isArabic ? 'الأذان القادم' : 'Next adhan'),
                        style: SakeenahV4Type.meta(palette).copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        countdown?.prayerName ??
                            (_isArabic ? 'مواقيت الصلاة' : 'Prayer times'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  timerText,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    color: Color(0xFFF2D8A4),
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (countdown == null) ...[
            const SizedBox(height: 10),
            TextButton(
              onPressed: widget.onOpenPrayer,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: Text(_isArabic ? 'افتح مواقيت الصلاة' : 'Open prayer times'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    final palette = _palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: SakeenahV4Type.section(palette)),
        const SizedBox(height: 3),
        Text(subtitle, style: SakeenahV4Type.meta(palette)),
      ],
    );
  }

  Widget _dailyTasks() {
    final palette = _palette;
    const tasks = <({String id, String ar, String en, IconData icon})>[
      (id: 'quran_wird', ar: 'ورد القرآن', en: 'Quran wird', icon: Icons.menu_book_rounded),
      (id: 'taraweeh', ar: 'التراويح', en: 'Taraweeh', icon: Icons.mosque_outlined),
      (id: 'sadaqah', ar: 'الصدقة', en: 'Charity', icon: Icons.volunteer_activism_outlined),
      (id: 'evening_adhkar', ar: 'أذكار المساء', en: 'Evening adhkar', icon: Icons.spa_outlined),
    ];
    final completed = _todayTasks;

    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          for (var index = 0; index < tasks.length; index++) ...[
            if (index > 0) Divider(height: 1, thickness: 0.7, color: palette.line),
            Material(
              color: palette.surfaceRaised,
              child: ListTile(
              onTap: _saving ? null : () => _toggleTask(tasks[index].id),
              contentPadding: const EdgeInsetsDirectional.fromSTEB(15, 2, 12, 2),
              leading: Icon(
                tasks[index].icon,
                color: completed.contains(tasks[index].id)
                    ? palette.positive
                    : palette.inkMuted,
                size: 22,
              ),
              title: Text(
                _isArabic ? tasks[index].ar : tasks[index].en,
                style: SakeenahV4Type.body(palette).copyWith(
                  color: completed.contains(tasks[index].id)
                      ? palette.inkMuted
                      : palette.ink,
                  fontWeight: FontWeight.w700,
                  decoration: completed.contains(tasks[index].id)
                      ? TextDecoration.lineThrough
                      : TextDecoration.none,
                ),
              ),
              trailing: Checkbox.adaptive(
                value: completed.contains(tasks[index].id),
                activeColor: palette.positive,
                onChanged: _saving ? null : (_) => _toggleTask(tasks[index].id),
              ),
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 14),
            child: Row(
              children: [
                Icon(Icons.check_circle_outline_rounded,
                    size: 16, color: palette.positive),
                const SizedBox(width: 7),
                Text(
                  _isArabic
                      ? _localizeDigits(completed.length.toString()) + ' من ٤ مهام مكتملة'
                      : completed.length.toString() + ' of 4 completed',
                  style: SakeenahV4Type.meta(palette),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _weeklyProgressCard(double progress, bool graceUsed) {
    final palette = _palette;
    final today = _wallNow;
    final streak = _streak;
    final todayKey = RamadanProgressStore.dateKey(today);
    final graceDays = streak.graceDayKeys;
    const arabicDays = ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'];
    const englishDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: palette.surfaceRaised,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 7,
                        strokeCap: StrokeCap.round,
                        backgroundColor: palette.line,
                        valueColor: AlwaysStoppedAnimation<Color>(palette.copper),
                      ),
                    ),
                    Text(
                      _localizeDigits((progress * 100).round().toString()) + '%',
                      style: SakeenahV4Type.section(palette).copyWith(fontSize: 17),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isArabic ? 'تقدّم هذا الأسبوع' : 'This week',
                      style: SakeenahV4Type.section(palette).copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isArabic
                          ? _localizeDigits(_weeklyCompletedTasks.toString()) + ' من ٢٨ مهمة'
                          : _weeklyCompletedTasks.toString() + ' of 28 tasks',
                      style: SakeenahV4Type.meta(palette),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.local_fire_department_rounded,
                            color: palette.copper, size: 18),
                        const SizedBox(width: 5),
                        Text(
                          _isArabic
                              ? 'سلسلة ' + _localizeDigits(streak.streakDays.toString()) + ' يوم'
                              : streak.completedDays.toString() + '-day streak',
                          style: SakeenahV4Type.body(palette).copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Row(
            children: List.generate(7, (index) {
              final date = _weekStart.add(Duration(days: index));
              final key = RamadanProgressStore.dateKey(date);
              final done = _tasksByDate[key]?.isNotEmpty ?? false;
              final grace = graceDays.contains(key);
              final isToday = key == todayKey;
              final label = _isArabic ? arabicDays[index] : englishDays[index];
              final fill = done
                  ? palette.positive
                  : grace
                      ? palette.copperSoft
                      : palette.surface;
              final border = isToday ? palette.copper : palette.line;

              return Expanded(
                child: Column(
                  children: [
                    Text(
                      label,
                      style: SakeenahV4Type.meta(palette).copyWith(
                        color: isToday ? palette.copper : palette.inkMuted,
                        fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: fill,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: border,
                          width: isToday ? 1.6 : 0.8,
                        ),
                      ),
                      child: Icon(
                        done
                            ? Icons.check_rounded
                            : grace
                                ? Icons.favorite_rounded
                                : isToday
                                    ? Icons.circle_outlined
                                    : Icons.remove_rounded,
                        size: 16,
                        color: done
                            ? Colors.white
                            : grace
                                ? palette.copper
                                : palette.inkFaint,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
          const SizedBox(height: 13),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              children: [
                Icon(Icons.favorite_border_rounded,
                    color: palette.copper, size: 16),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    graceUsed
                        ? (_isArabic
                            ? 'استخدمت يوم السماح هذا الأسبوع؛ ما زال بإمكانك المتابعة.'
                            : 'Your weekly grace day is used. You can keep going.')
                        : (_isArabic
                            ? 'لك يوم سماح واحد كل أسبوع؛ اليوم الفائت لا يقطع السلسلة.'
                            : 'One grace day each week. One missed day will not break your streak.'),
                    style: SakeenahV4Type.meta(palette).copyWith(height: 1.55),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _prayerErrorCard() {
    final palette = _palette;
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: palette.negative.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.negative.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_outlined, color: palette.negative),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _prayerError!,
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.ink),
            ),
          ),
          TextButton(
            onPressed: widget.onOpenPrayer,
            child: Text(_isArabic ? 'الصلاة' : 'Prayer'),
          ),
        ],
      ),
    );
  }
}

class _RamadanAdhanCountdown {
  final String title;
  final String prayerName;
  final int hours;
  final int minutes;
  final int seconds;

  const _RamadanAdhanCountdown({
    required this.title,
    required this.prayerName,
    required this.hours,
    required this.minutes,
    required this.seconds,
  });
}

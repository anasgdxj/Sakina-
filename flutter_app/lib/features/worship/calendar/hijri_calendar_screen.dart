import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/bridge/android_native_bridge.dart';
import '../../../design/sakeenah_v4_tokens.dart';

class HijriCalendarScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;

  const HijriCalendarScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<HijriCalendarScreen> createState() => _HijriCalendarScreenState();
}

class _HijriCalendarScreenState extends State<HijriCalendarScreen> {
  static const _plannedDaysKey = 'sakeenah_v4_planned_fast_days_v1';
  Map<String, dynamic>? _snapshot;
  List<Map<String, dynamic>> _monthDays = const [];
  Set<String> _plannedDays = {};
  bool _loading = true;
  String? _error;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait<dynamic>([
        AndroidNativeBridge.getHijriSnapshot(),
        SharedPreferences.getInstance(),
      ]);
      final snapshot = values[0] as Map<String, dynamic>;
      final preferences = values[1] as SharedPreferences;
      final rawDays = snapshot['monthGrid'];
      final days = rawDays is List
          ? rawDays.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList()
          : <Map<String, dynamic>>[];
      final stored = preferences.getStringList(_plannedDaysKey) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _monthDays = days;
        _plannedDays = stored.toSet();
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

  String _dayKey(Map<String, dynamic> day) {
    final year = (_snapshot?['hijriYear'] as num?)?.toInt() ?? 0;
    final month = (_snapshot?['hijriMonthIndex'] as num?)?.toInt() ?? 0;
    final number = (day['hijriDay'] as num?)?.toInt() ?? 0;
    return '$year-$month-$number';
  }

  Future<void> _togglePlan(Map<String, dynamic> day) async {
    final key = _dayKey(day);
    if (key.endsWith('-0')) return;
    final next = Set<String>.from(_plannedDays);
    if (!next.add(key)) next.remove(key);
    setState(() => _plannedDays = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_plannedDaysKey, next.toList()..sort());
    } catch (_) {
      if (mounted) {
        setState(() => _error = _isArabic
            ? 'تعذّر حفظ أيام الصيام المخطط لها.'
            : 'Could not save your planned fast days.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    if (_loading) return _stateView(
      _isArabic ? 'نفتح التقويم الهجري' : 'Opening the Hijri calendar',
      _isArabic ? 'نحسب الشهر من محرك التقويم على الجهاز.' : 'Loading the on-device lunar calendar.',
      loading: true,
    );
    if (_snapshot == null) {
      return _stateView(
        _isArabic ? 'تعذّر تحميل التقويم' : 'Calendar unavailable',
        _error ?? '',
        loading: false,
        retry: true,
      );
    }
    final snapshot = _snapshot!;
    final monthName = snapshot['hijriMonthNameArabic']?.toString() ?? '';
    final year = (snapshot['hijriYear'] as num?)?.toInt() ?? 0;
    final day = (snapshot['hijriDay'] as num?)?.toInt() ?? 0;
    final highlights = (snapshot['upcomingHighlights'] as List?)
            ?.map((item) => item.toString())
            .toList(growable: false) ??
        const <String>[];
    final whiteDayToday = snapshot['isWhiteDayToday'] == true;
    final mondayThursday = snapshot['isMondayOrThursday'] == true;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 23, 22, 34),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(_isArabic ? 'المواسم' : 'Seasons', style: SakeenahV4Type.display(palette)),
              const SizedBox(height: 7),
              Text(
                _isArabic ? 'التقويم الهجري وأيام الصيام' : 'Hijri calendar and fasting days',
                style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: 24),
              Text(
                monthName,
                style: SakeenahV4Type.display(palette).copyWith(fontSize: 33),
              ),
              const SizedBox(height: 2),
              Text(
                _isArabic ? '$year هـ' : '$year AH',
                style: SakeenahV4Type.meta(palette).copyWith(color: palette.copper),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _signalLine(
                    icon: Icons.brightness_5_outlined,
                    title: _isArabic ? 'الأيام البيض' : 'White days',
                    subtitle: whiteDayToday
                        ? (_isArabic ? 'اليوم منها' : 'Today is one')
                        : (_isArabic ? '13 و14 و15 من الشهر' : '13th, 14th and 15th'),
                    active: whiteDayToday,
                  )),
                  const SizedBox(width: 10),
                  Expanded(child: _signalLine(
                    icon: Icons.nights_stay_outlined,
                    title: _isArabic ? 'الإثنين والخميس' : 'Mon & Thu',
                    subtitle: mondayThursday
                        ? (_isArabic ? 'اليوم أحدهما' : 'Today is one')
                        : (_isArabic ? 'موعد أسبوعي' : 'Weekly sunnah days'),
                    active: mondayThursday,
                  )),
                ],
              ),
              const SizedBox(height: 25),
              Text(
                _isArabic ? 'أيام الشهر' : 'Days of the month',
                style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
              ),
              const SizedBox(height: 12),
              _weekdayLabels(),
              const SizedBox(height: 8),
              _calendarGrid(),
              const SizedBox(height: 12),
              Text(
                _isArabic
                    ? 'المؤشر النحاسي لليوم، والدائرة السماوية للأيام التي يُستحب صيامها وفق التقويم.'
                    : 'Copper marks today; mineral circles mark days identified for recommended fasting.',
                style: SakeenahV4Type.meta(palette),
              ),
              const SizedBox(height: 25),
              Divider(height: 1, color: palette.line),
              const SizedBox(height: 18),
              Text(
                _isArabic ? 'مناسبات قادمة' : 'Upcoming occasions',
                style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
              ),
              if (highlights.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    _isArabic ? 'لا توجد مناسبة قريبة في بيانات التقويم الحالية.' : 'No upcoming occasion is currently listed.',
                    style: SakeenahV4Type.meta(palette),
                  ),
                )
              else
                ...highlights.map((value) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Icon(Icons.circle, size: 6, color: palette.copper),
                          const SizedBox(width: 10),
                          Expanded(child: Text(value, style: SakeenahV4Type.body(palette))),
                        ],
                      ),
                    )),
              const SizedBox(height: 14),
              Text(
                _isArabic ? 'خطّط لصيامك' : 'Plan your fasts',
                style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
              ),
              const SizedBox(height: 5),
              Text(
                _isArabic ? 'علّم الأيام التي تنوي صيامها، ويبقى التخطيط محفوظاً على جهازك.' : 'Mark the days you intend to fast. Your plan stays on this device.',
                style: SakeenahV4Type.meta(palette),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: SakeenahV4Type.meta(palette).copyWith(color: palette.negative)),
              ],
            ]),
          ),
        ),
      ],
    );
  }

  Widget _signalLine({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool active,
  }) {
    final palette = _palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: active ? palette.mineral : palette.line),
        borderRadius: BorderRadius.circular(12),
        color: active ? palette.mineralSoft : Colors.transparent,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: active ? palette.mineral : palette.inkMuted),
          const SizedBox(height: 8),
          Text(title, style: SakeenahV4Type.body(palette).copyWith(fontWeight: FontWeight.w700)),
          Text(subtitle, style: SakeenahV4Type.meta(palette)),
        ],
      ),
    );
  }

  Widget _weekdayLabels() {
    final labels = _isArabic
        ? const ['أحد', 'إثن', 'ثلا', 'أرب', 'خمي', 'جمع', 'سبت']
        : const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Row(
      children: labels.map((label) => Expanded(
        child: Center(child: Text(label, style: SakeenahV4Type.meta(_palette))),
      )).toList(growable: false),
    );
  }

  Widget _calendarGrid() {
    final palette = _palette;
    final firstDay = _monthDays.isNotEmpty
        ? ((_monthDays.first['dayOfWeekCalendar'] as num?)?.toInt() ?? 1)
        : 1;
    final leading = (firstDay - 1).clamp(0, 6).toInt();
    final itemCount = leading + _monthDays.length;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 8,
        crossAxisSpacing: 5,
        childAspectRatio: 0.9,
      ),
      itemBuilder: (context, index) {
        if (index < leading) return const SizedBox.shrink();
        final date = _monthDays[index - leading];
        final number = (date['hijriDay'] as num?)?.toInt() ?? 0;
        final isToday = date['isToday'] == true;
        final isWhiteDay = date['isWhiteDay'] == true;
        final isSunnah = date['isSunnahFastingDay'] == true;
        final planned = _plannedDays.contains(_dayKey(date));
        return InkWell(
          onTap: number > 0 ? () => _togglePlan(date) : null,
          borderRadius: BorderRadius.circular(99),
          child: Container(
            decoration: BoxDecoration(
              color: isToday ? palette.copperSoft : planned ? palette.mineralSoft : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: isToday ? palette.copper : planned ? palette.mineral : Colors.transparent,
              ),
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  number == 0 ? '' : '$number',
                  style: TextStyle(
                    color: isToday ? palette.copper : palette.ink,
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
                    fontSize: 11,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (isWhiteDay || isSunnah)
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(color: palette.mineral, shape: BoxShape.circle),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _dayKey(Map<String, dynamic> day) {
    final year = (_snapshot?['hijriYear'] as num?)?.toInt() ?? 0;
    final month = (_snapshot?['hijriMonthIndex'] as num?)?.toInt() ?? 0;
    final number = (day['hijriDay'] as num?)?.toInt() ?? 0;
    return '$year-$month-$number';
  }

  Future<void> _togglePlan(Map<String, dynamic> day) async {
    final key = _dayKey(day);
    if (key.endsWith('-0')) return;
    final next = Set<String>.from(_plannedDays);
    if (!next.add(key)) next.remove(key);
    setState(() => _plannedDays = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_plannedDaysKey, next.toList()..sort());
    } catch (_) {
      if (mounted) {
        setState(() => _error = _isArabic
            ? 'تعذّر حفظ أيام الصيام المخطط لها.'
            : 'Could not save your planned fast days.');
      }
    }
  }

  Widget _stateView(String title, String subtitle, {required bool loading, bool retry = false}) {
    final palette = _palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: SakeenahV4Type.section(palette)),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center, style: SakeenahV4Type.body(palette)),
            if (loading) ...[
              const SizedBox(height: 18),
              LinearProgressIndicator(minHeight: 2, color: palette.copper, backgroundColor: palette.line),
            ],
            if (retry) ...[
              const SizedBox(height: 14),
              TextButton(onPressed: _load, child: Text(_isArabic ? 'إعادة المحاولة' : 'Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

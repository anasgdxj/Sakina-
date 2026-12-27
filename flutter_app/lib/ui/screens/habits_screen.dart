import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/khatmah_planner.dart';
import '../../core/theme/sanctuary_v3_tokens.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../widgets/sanctuary_dock_clearance.dart';
import '../widgets/sanctuary_state_card.dart';
import '../widgets/sanctuary_khatmah_card.dart';

class HabitsScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  const HabitsScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  List<Map<String, dynamic>> _logs = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;
  KhatmahPlan? _khatmahPlan;
  bool _khatmahSaving = false;

  static const String _khatmahStorageKey = 'sakeenah_khatmah_plan_v1';

  bool get _isAr => widget.isArabic;
  String get _todayKey {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Map<String, dynamic> get _today =>
      _logs.cast<Map<String, dynamic>?>().firstWhere(
            (row) => row?['dateKey'] == _todayKey,
            orElse: () => null,
          ) ??
      <String, dynamic>{'dateKey': _todayKey, 'quranPagesRead': 0};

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
      final rows = await AndroidNativeBridge.getHabitLogs();
      if (!mounted) return;
      final plan = await _restoreKhatmahPlan(rows);
      if (!mounted) return;
      setState(() {
        _logs = rows;
        _khatmahPlan = plan;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _isAr ? 'تعذّر تحميل سجل العادات من قاعدة بيانات الجهاز.' : 'Could not load habit records from this device.';
      });
    }
  }

  Future<void> _update(String field, {bool? enabled, int? pagesDelta}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final rows = await AndroidNativeBridge.updateHabitLog(
        field: field,
        enabled: enabled,
        pagesDelta: pagesDelta,
      );
      if (!mounted) return;
      final plan = _khatmahPlan == null ? null : _planForLogs(_khatmahPlan!, rows);
      setState(() {
        _logs = rows;
        if (plan != null) _khatmahPlan = plan;
      });
      if (plan != null) await _persistKhatmahPlan(plan);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = _isAr ? 'لم يتم حفظ التغيير. حاول مرة أخرى.' : 'The change was not saved. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  int get _pagesRead => (_today['quranPagesRead'] as num?)?.toInt() ?? 0;

  int _totalPagesRead(List<Map<String, dynamic>> logs) {
    final total = logs.fold<int>(
      0,
      (sum, row) =>
          sum + (((row['quranPagesRead'] as num?)?.toInt() ?? 0).clamp(0, 604).toInt()),
    );
    return total.clamp(0, 604).toInt();
  }

  KhatmahPlan _planForLogs(KhatmahPlan plan, List<Map<String, dynamic>> logs) {
    return KhatmahPlan(
      targetDays: plan.safeTargetDays,
      currentPage: _totalPagesRead(logs),
      startDate: plan.startDate,
      totalPages: plan.totalPages,
    );
  }

  Future<KhatmahPlan> _restoreKhatmahPlan(List<Map<String, dynamic>> logs) async {
    KhatmahPlan? saved;
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_khatmahStorageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          saved = KhatmahPlan.fromJson(Map<String, Object?>.from(decoded));
        }
      }
    } catch (_) {
      saved = null;
    }
    final plan = _planForLogs(
      saved ??
          KhatmahPlan(
            targetDays: 30,
            currentPage: 0,
            startDate: DateTime.now(),
          ),
      logs,
    );
    await _persistKhatmahPlan(plan);
    return plan;
  }

  Future<void> _persistKhatmahPlan(KhatmahPlan plan) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_khatmahStorageKey, jsonEncode(plan.toJson()));
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = _isAr
              ? 'تعذّر حفظ خطة الختمة محلياً.'
              : 'Could not save the Khatmah plan locally.';
        });
      }
    }
  }

  Future<void> _chooseKhatmahTarget() async {
    final current = _khatmahPlan?.safeTargetDays ?? 30;
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(_isAr ? 'مدة الختمة' : 'Khatmah duration'),
        children: kKhatmahPresetDays.map((days) {
          return RadioListTile<int>(
            value: days,
            groupValue: current,
            title: Text(_isAr ? '$days يوماً' : '$days days'),
            onChanged: (value) => Navigator.of(dialogContext).pop(value),
          );
        }).toList(growable: false),
      ),
    );
    if (selected == null || !mounted) return;
    final base = _khatmahPlan ??
        KhatmahPlan(targetDays: 30, currentPage: 0, startDate: DateTime.now());
    final plan = _planForLogs(base.withTargetDays(selected), _logs);
    setState(() => _khatmahPlan = plan);
    await _persistKhatmahPlan(plan);
  }

  Future<void> _logDailyKhatmahWird() async {
    final plan = _khatmahPlan;
    if (plan == null || _khatmahSaving || _saving || plan.isCompleted) return;
    final remaining = plan.remainingPages;
    if (remaining <= 0) return;
    setState(() => _khatmahSaving = true);
    try {
      await _update(
        'quranPagesReadDelta',
        pagesDelta: plan.pagesPerDay.clamp(1, remaining).toInt(),
      );
    } finally {
      if (mounted) setState(() => _khatmahSaving = false);
    }
  }

  int _score(Map<String, dynamic> row) {
    const fields = [
      'fajrDone', 'dhuhrDone', 'asrDone', 'maghribDone', 'ishaDone',
      'morningAdhkarDone', 'eveningAdhkarDone', 'charityOrGoodDeed',
    ];
    return fields.where((field) => row[field] == true).length;
  }

  Map<String, dynamic>? _recordFor(DateTime day) {
    final key = '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
    for (final row in _logs) {
      if (row['dateKey'] == key) return row;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final dockClearance = sanctuaryDockBottomPadding(context);
    final palette = widget.palette;
    if (_loading) {
      return Column(
        children: [
          _pageHeader(palette),
          Expanded(
            child: Center(
              child: SanctuaryStateCard.loading(
                title: _isAr ? 'جارٍ تحميل سجل العادات' : 'Loading habit records',
                message: _isAr ? 'يتم تجهيز بياناتك المحلية.' : 'Preparing your local data.',
                isArabic: _isAr,
                accentColor: palette.terracotta,
                surfaceColor: palette.surface,
                borderColor: palette.hairline,
                inkColor: palette.ink,
                mutedInkColor: palette.inkMuted,
              ),
            ),
          ),
        ],
      );
    }
    if (_error != null && _logs.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(18, 14, 18, dockClearance),
        children: [
          _pageHeader(palette),
          const SizedBox(height: 18),
          SanctuaryStateCard.error(
            title: _isAr ? 'تعذّر تحميل سجل العادات' : 'Could not load habit records',
            message: _error,
            isArabic: _isAr,
            primaryActionLabel: _isAr ? 'إعادة المحاولة' : 'Retry',
            onPrimaryAction: _load,
            accentColor: palette.terracotta,
            surfaceColor: palette.surface,
            borderColor: palette.hairline,
            inkColor: palette.ink,
            mutedInkColor: palette.inkMuted,
          ),
        ],
      );
    }

    final completed = _score(_today);
    final sevenDays = List.generate(7, (index) => DateTime.now().subtract(Duration(days: 6 - index)));
    final thirtyDayScores = List.generate(30, (index) {
      final day = DateTime.now().subtract(Duration(days: 29 - index));
      final row = _recordFor(day);
      return row == null ? 0 : _score(row);
    });
    final activeDays = thirtyDayScores.where((score) => score > 0).length;

    return ListView(
      padding: EdgeInsets.fromLTRB(18, 14, 18, dockClearance),
      children: [
        _pageHeader(palette),
        const SizedBox(height: 12),
        if (_khatmahPlan != null) ...[
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: _khatmahSaving ? null : _chooseKhatmahTarget,
              icon: const Icon(Icons.tune_rounded, size: 17),
              label: Text(_isAr ? 'تغيير مدة الختمة' : 'Change Khatmah pace'),
            ),
          ),
          SanctuaryKhatmahCard(
            plan: _planForLogs(_khatmahPlan!, _logs),
            isArabic: _isAr,
            palette: SanctuaryV3Palette.ofBrightness(Theme.of(context).brightness),
            onLogDailyWird: _logDailyKhatmahWird,
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: palette.surface, border: Border.all(color: palette.hairline), borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_isAr ? 'إنجاز اليوم' : 'Today’s progress', style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800)),
                  Text('$completed / 8', style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w900, fontSize: 18)),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: completed / 8,
                  minHeight: 8,
                  color: palette.terracotta,
                  backgroundColor: palette.hairline,
                ),
              ),
              const SizedBox(height: 8),
              Text(_isAr ? 'أيام نشطة خلال آخر 30 يوماً: $activeDays' : 'Active days in the last 30 days: $activeDays', style: TextStyle(color: palette.inkMuted, fontSize: 11)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _sectionTitle(_isAr ? 'الصلوات الخمس' : 'The five prayers', palette),
        const SizedBox(height: 7),
        ...[
          ('fajrDone', _isAr ? 'الفجر' : 'Fajr'),
          ('dhuhrDone', _isAr ? 'الظهر' : 'Dhuhr'),
          ('asrDone', _isAr ? 'العصر' : 'Asr'),
          ('maghribDone', _isAr ? 'المغرب' : 'Maghrib'),
          ('ishaDone', _isAr ? 'العشاء' : 'Isha'),
        ].map((entry) => _checkRow(entry.$1, entry.$2, palette)),
        const SizedBox(height: 14),
        _sectionTitle(_isAr ? 'الورد والعمل الصالح' : 'Daily worship', palette),
        const SizedBox(height: 7),
        _checkRow('morningAdhkarDone', _isAr ? 'أذكار الصباح' : 'Morning adhkar', palette),
        _checkRow('eveningAdhkarDone', _isAr ? 'أذكار المساء' : 'Evening adhkar', palette),
        _checkRow('charityOrGoodDeed', _isAr ? 'صدقة أو عمل خير' : 'Charity or good deed', palette),
        const SizedBox(height: 14),
        _sectionTitle(_isAr ? 'ورد القرآن اليومي' : 'Quran reading today', palette),
        const SizedBox(height: 7),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: palette.surface, border: Border.all(color: palette.hairline), borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Expanded(child: Text(_isAr ? 'الصفحات المقروءة' : 'Pages read', style: TextStyle(color: palette.ink, fontWeight: FontWeight.w700))),
              IconButton(
                tooltip: _isAr ? 'إنقاص صفحة' : 'Remove a page',
                onPressed: _saving || _pagesRead == 0 ? null : () => _update('quranPagesReadDelta', pagesDelta: -1),
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$_pagesRead', style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w900, fontSize: 18)),
              IconButton(
                tooltip: _isAr ? 'إضافة صفحة' : 'Add a page',
                onPressed: _saving || _pagesRead >= 604 ? null : () => _update('quranPagesReadDelta', pagesDelta: 1),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _sectionTitle(_isAr ? 'إيقاع آخر 7 أيام' : 'Last 7 days', palette),
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          decoration: BoxDecoration(color: palette.surface, border: Border.all(color: palette.hairline), borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: sevenDays.map((day) {
              final row = _recordFor(day);
              final score = row == null ? 0 : _score(row);
              final label = _isAr
                  ? ['إ', 'ث', 'ر', 'خ', 'ج', 'س', 'ح'][day.weekday - 1]
                  : ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1];
              return Column(
                children: [
                  Container(
                    width: 20,
                    height: 62,
                    alignment: Alignment.bottomCenter,
                    decoration: BoxDecoration(color: palette.hairline, borderRadius: BorderRadius.circular(20)),
                    child: FractionallySizedBox(
                      heightFactor: score == 0 ? .04 : score / 8,
                      child: Container(
                        decoration: BoxDecoration(color: palette.terracotta, borderRadius: BorderRadius.circular(20)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(label, style: TextStyle(color: palette.inkMuted, fontSize: 10)),
                ],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        _sectionTitle(_isAr ? 'ملخص 30 يوماً' : '30-day overview', palette),
        const SizedBox(height: 8),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: thirtyDayScores.map((score) => Container(
            width: 17,
            height: 17,
            decoration: BoxDecoration(
              color: score == 0 ? palette.hairline : palette.terracotta.withValues(alpha: .25 + (score / 8) * .7),
              borderRadius: BorderRadius.circular(4),
            ),
          )).toList(),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: TextStyle(color: palette.terracotta, fontSize: 12)),
        ],
        if (_saving) ...[
          const SizedBox(height: 10),
          LinearProgressIndicator(color: palette.terracotta, backgroundColor: palette.hairline),
        ],
      ],
    );
  }

  Widget _pageHeader(SakeenahSanctuaryPalette palette) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_isAr ? 'متابعة العادات' : 'Daily habits', style: TextStyle(color: palette.ink, fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            Text(_isAr ? 'سجلّك اليومي محفوظ محلياً على الجهاز.' : 'Your daily progress is stored locally on this device.', style: TextStyle(color: palette.inkMuted, fontSize: 12)),
          ],
        ),
      );

  Widget _sectionTitle(String title, SakeenahSanctuaryPalette palette) => Text(
        title,
        style: TextStyle(color: palette.ink, fontWeight: FontWeight.w900, fontSize: 15),
      );

  Widget _checkRow(String field, String label, SakeenahSanctuaryPalette palette) {
    final checked = _today[field] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: palette.hairline),
          borderRadius: BorderRadius.circular(13),
        ),
        clipBehavior: Clip.antiAlias,
        child: CheckboxListTile(
          value: checked,
          onChanged: _saving ? null : (value) => _update(field, enabled: value ?? false),
          activeColor: palette.terracotta,
          title: Text(label, style: TextStyle(color: palette.ink, fontWeight: FontWeight.w600, fontSize: 13)),
          controlAffinity: ListTileControlAffinity.leading,
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10),
        ),
      ),
    );
  }}

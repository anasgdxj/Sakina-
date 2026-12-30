import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/bridge/android_native_bridge.dart';
import '../../../core/services/khatmah_planner.dart';
import '../../../design/sakeenah_v4_tokens.dart';

class KhatmahScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;

  const KhatmahScreen({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  @override
  State<KhatmahScreen> createState() => _KhatmahScreenState();
}

class _KhatmahScreenState extends State<KhatmahScreen> {
  static const _storageKey = 'sakeenah_khatmah_plan_v1';
  KhatmahPlan? _plan;
  List<Map<String, dynamic>> _logs = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  int get _todayPages {
    final now = DateTime.now();
    final key = '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    for (final row in _logs) {
      if (row['dateKey'] == key) {
        final value = row['quranPagesRead'];
        return value is num ? value.toInt().clamp(0, 604).toInt() : 0;
      }
    }
    return 0;
  }

  KhatmahPlan? get _currentPlan {
    final plan = _plan;
    if (plan == null) return null;
    return KhatmahPlan(
      targetDays: plan.safeTargetDays,
      currentPage: quranPagesReadDuringPlan(
        _logs,
        startDate: plan.startDate,
      ),
      startDate: plan.startDate,
      totalPages: plan.totalPages,
    );
  }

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
      final results = await Future.wait<dynamic>([
        AndroidNativeBridge.getHabitLogs(),
        SharedPreferences.getInstance(),
      ]);
      final logs = results[0] as List<Map<String, dynamic>>;
      final preferences = results[1] as SharedPreferences;
      KhatmahPlan? plan;
      final raw = preferences.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          plan = KhatmahPlan.fromJson(Map<String, Object?>.from(decoded));
        }
      }
      if (!mounted) return;
      setState(() {
        _logs = logs;
        _plan = plan;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _persist(KhatmahPlan plan) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, jsonEncode(plan.toJson()));
  }

  Future<int?> _showCustomDurationDialog() async {
    final controller = TextEditingController(text: '45');
    String? validationError;
    try {
      return await showDialog<int>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, updateDialog) => AlertDialog(
            backgroundColor: _palette.surfaceRaised,
            title: Text(_isArabic ? 'مدة مخصصة' : 'Custom duration'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isArabic
                      ? 'اختر مدة بين يوم واحد و365 يوماً.'
                      : 'Choose a duration between 1 and 365 days.',
                  style: SakeenahV4Type.meta(_palette),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: _isArabic ? 'عدد الأيام' : 'Number of days',
                    errorText: validationError,
                    suffixText: _isArabic ? 'يوم' : 'days',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(_isArabic ? 'إلغاء' : 'Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final days = int.tryParse(controller.text.trim());
                  if (days == null || days < 1 || days > 365) {
                    updateDialog(() {
                      validationError = _isArabic
                          ? 'أدخل رقماً صحيحاً من 1 إلى 365.'
                          : 'Enter a whole number from 1 to 365.';
                    });
                    return;
                  }
                  Navigator.pop(dialogContext, days);
                },
                child: Text(_isArabic ? 'اعتماد' : 'Apply'),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _createOrChangePlan() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: _palette.surfaceRaised,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 8, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isArabic ? 'مدة الختمة' : 'Khatmah duration',
                style: SakeenahV4Type.section(_palette),
              ),
              const SizedBox(height: 8),
              Text(
                _isArabic ? 'اختر إيقاعاً يناسب يومك.' : 'Choose a pace that fits your day.',
                style: SakeenahV4Type.meta(_palette),
              ),
              const SizedBox(height: 12),
              for (final days in kKhatmahPresetDays)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_isArabic ? '$days يوماً' : '$days days'),
                  subtitle: Text(
                    _isArabic
                        ? '${(604 / days).ceil()} صفحة يومياً تقريباً'
                        : 'About ${(604 / days).ceil()} pages per day',
                    style: SakeenahV4Type.meta(_palette),
                  ),
                  trailing: _plan?.safeTargetDays == days
                      ? Icon(Icons.check_circle, color: _palette.copper)
                      : null,
                  onTap: () => Navigator.pop(context, days),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.edit_calendar_rounded, color: _palette.copper),
                title: Text(_isArabic ? 'مدة مخصصة' : 'Custom duration'),
                subtitle: Text(
                  _isArabic ? 'من يوم إلى 365 يوماً' : 'From 1 to 365 days',
                  style: SakeenahV4Type.meta(_palette),
                ),
                onTap: () async {
                  final customDays = await _showCustomDurationDialog();
                  if (customDays != null && context.mounted) {
                    Navigator.pop(context, customDays);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;

    final existing = _currentPlan;
    final next = existing == null
        ? KhatmahPlan(
            targetDays: selected,
            currentPage: 0,
            startDate: DateTime.now(),
          )
        : existing.withTargetDays(selected);
    setState(() {
      _plan = next;
      _saving = true;
    });
    try {
      await _persist(next);
      if (!mounted) return;
      _showMessage(_isArabic ? 'حُفظت خطة الختمة.' : 'Khatmah plan saved.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = _isArabic ? 'تعذّر حفظ الخطة.' : 'Could not save the plan.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _startFreshPlan() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: _palette.surfaceRaised,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 8, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_isArabic ? 'بدء ختمة جديدة' : 'Start a new Khatmah',
                  style: SakeenahV4Type.section(_palette)),
              const SizedBox(height: 8),
              Text(
                _isArabic ? 'سيبدأ الحساب من اليوم، دون احتساب القراءة السابقة.' : 'Progress begins today; previous reading will not be counted.',
                style: SakeenahV4Type.meta(_palette),
              ),
              const SizedBox(height: 12),
              for (final days in kKhatmahPresetDays)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(_isArabic ? '$days يوماً' : '$days days'),
                  subtitle: Text(_isArabic ? '${(604 / days).ceil()} صفحة يومياً' : '${(604 / days).ceil()} pages daily'),
                  onTap: () => Navigator.pop(context, days),
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.edit_calendar_rounded, color: _palette.copper),
                title: Text(_isArabic ? 'مدة مخصصة' : 'Custom duration'),
                subtitle: Text(
                  _isArabic ? 'من يوم إلى 365 يوماً' : 'From 1 to 365 days',
                  style: SakeenahV4Type.meta(_palette),
                ),
                onTap: () async {
                  final customDays = await _showCustomDurationDialog();
                  if (customDays != null && context.mounted) {
                    Navigator.pop(context, customDays);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final fresh = KhatmahPlan(
      targetDays: selected,
      currentPage: 0,
      startDate: DateTime.now(),
    );
    setState(() {
      _plan = fresh;
      _saving = true;
      _error = null;
    });
    try {
      await _persist(fresh);
      _showMessage(_isArabic ? 'بدأت ختمة جديدة.' : 'A new Khatmah has started.');
    } catch (_) {
      if (mounted) setState(() => _error = _isArabic ? 'تعذّر حفظ الخطة الجديدة.' : 'Could not save the new plan.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logDailyWird() async {
    final plan = _currentPlan;
    if (plan == null || _saving || plan.isCompleted) return;
    final remaining = plan.remainingPages;
    final dailyGoal = plan.recommendedPagesPerDay();
    final dailyRemaining = (dailyGoal - _todayPages).clamp(0, remaining).toInt();
    if (dailyRemaining <= 0) {
      _showMessage(_isArabic ? 'أُنجز ورد اليوم بالفعل.' : 'Today’s wird is already logged.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final rows = await AndroidNativeBridge.updateHabitLog(
        field: 'quranPagesReadDelta',
        pagesDelta: dailyRemaining,
      );
      if (!mounted) return;
      setState(() => _logs = rows);
      _showMessage(
        _isArabic ? 'سُجّل ورد اليوم: $dailyRemaining صفحة.' : 'Logged today’s wird: $dailyRemaining pages.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _prayerTargetsLabel(KhatmahPlan plan) {
    const arabicNames = <String>['الفجر', 'الظهر', 'العصر', 'المغرب', 'العشاء'];
    const englishNames = <String>['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
    final names = _isArabic ? arabicNames : englishNames;
    final targets = plan.recommendedPrayerPageTargets();
    return List<String>.generate(
      5,
      (index) => '${names[index]} ${targets[index]}',
      growable: false,
    ).join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _palette.canvas,
      body: SafeArea(child: _buildScreenContent()),
    );
  }

  Widget _buildScreenContent() {

    final palette = _palette;
    if (_loading) {
      return _stateView(
        title: _isArabic ? 'نراجع وردك' : 'Reviewing your reading',
        subtitle: _isArabic ? 'نقرأ سجل القراءة المحفوظ على جهازك.' : 'Loading the reading history saved on this device.',
        loading: true,
      );
    }
    final plan = _currentPlan;
    if (plan == null) {
      return _stateView(
        title: _isArabic ? 'ختمة على إيقاعك' : 'A Khatmah at your pace',
        subtitle: _isArabic
            ? 'اختر مدة، وسنحسب الورد من بداية خطتك فقط.'
            : 'Choose a duration. Progress starts from the day your plan begins.',
        loading: false,
        actionLabel: _isArabic ? 'ابدأ خطة ختمة' : 'Start a Khatmah plan',
        onAction: _createOrChangePlan,
      );
    }

    final dailyGoal = plan.recommendedPagesPerDay();
    final dailyRemaining = (dailyGoal - _todayPages).clamp(0, plan.remainingPages).toInt();
    final delta = plan.pageDelta();
    final status = plan.statusLabel(isArabic: _isArabic);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 22, 22, 34),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Expanded(
                    child: Text(_isArabic ? 'الختمة' : 'Khatmah', style: SakeenahV4Type.display(palette)),
                  ),
                  IconButton(
                    tooltip: _isArabic ? 'تغيير المدة' : 'Change duration',
                    onPressed: _saving ? null : _createOrChangePlan,
                    icon: Icon(Icons.tune_rounded, color: palette.inkMuted),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                '$status',
                style: SakeenahV4Type.section(palette).copyWith(color: palette.copper, fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                _isArabic ? 'تقدّمك في هذه الخطة' : 'Progress in this plan',
                style: SakeenahV4Type.meta(palette),
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${plan.safeCurrentPage}',
                    style: SakeenahV4Type.display(palette).copyWith(fontSize: 54, height: 1),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 7, bottom: 5),
                    child: Text(
                      _isArabic ? 'من 604 صفحة' : 'of 604 pages',
                      style: SakeenahV4Type.meta(palette),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${(plan.progress * 100).round()}%',
                    style: TextStyle(color: palette.mineral, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: plan.progress,
                  minHeight: 6,
                  backgroundColor: palette.line,
                  color: palette.mineral,
                ),
              ),
              const SizedBox(height: 22),
              _detailRow(
                _isArabic ? 'المدة' : 'Duration',
                _isArabic ? '${plan.safeTargetDays} يوماً' : '${plan.safeTargetDays} days',
              ),
              _detailRow(
                _isArabic ? 'الورد اليومي' : 'Daily wird',
                _isArabic ? '${dailyGoal} صفحة' : '${dailyGoal} pages',
              ),
              _detailRow(
                _isArabic ? 'توزيع الورد على الصلوات' : 'Wird by prayer',
                _prayerTargetsLabel(plan),
              ),
              _detailRow(
                _isArabic ? 'الصفحات المتبقية' : 'Pages remaining',
                '${plan.remainingPages}',
              ),
              _detailRow(
                _isArabic ? 'الإنجاز مقارنة بالخطة' : 'Pace vs plan',
                delta >= 0
                    ? (_isArabic ? 'متقدم $delta صفحة' : '$delta pages ahead')
                    : (_isArabic ? 'متأخر ${delta.abs()} صفحة' : '${delta.abs()} pages behind'),
              ),
              const SizedBox(height: 28),
              Divider(height: 1, color: palette.line),
              const SizedBox(height: 20),
              Text(
                _isArabic ? 'ورد اليوم' : 'Today’s wird',
                style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
              ),
              const SizedBox(height: 6),
              Text(
                _isArabic
                    ? 'المسجّل اليوم: $_todayPages صفحة'
                    : 'Recorded today: $_todayPages pages',
                style: SakeenahV4Type.meta(palette),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _saving || plan.isCompleted || dailyRemaining == 0 ? null : _logDailyWird,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.copper,
                  foregroundColor: palette.canvas,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(
                  plan.isCompleted
                      ? (_isArabic ? 'أتممت الختمة' : 'Khatmah completed')
                      : dailyRemaining == 0
                          ? (_isArabic ? 'أتممت ورد اليوم' : 'Today’s wird completed')
                          : (_isArabic ? 'تسجيل $dailyRemaining صفحة' : 'Log $dailyRemaining pages'),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _saving ? null : _startFreshPlan,
                child: Text(_isArabic ? 'بدء ختمة جديدة' : 'Start a new Khatmah'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: SakeenahV4Type.meta(palette).copyWith(color: palette.negative)),
              ],
            ]),
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    final palette = _palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(child: Text(label, style: SakeenahV4Type.meta(palette))),
          Text(value, style: SakeenahV4Type.body(palette).copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _stateView({
    required String title,
    required String subtitle,
    required bool loading,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final palette = _palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: SakeenahV4Type.display(palette).copyWith(fontSize: 27)),
            const SizedBox(height: 9),
            Text(subtitle, style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted)),
            if (loading) ...[
              const SizedBox(height: 18),
              LinearProgressIndicator(minHeight: 2, color: palette.copper, backgroundColor: palette.line),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(actionLabel)),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: SakeenahV4Type.meta(palette).copyWith(color: palette.negative)),
              TextButton(onPressed: _load, child: Text(_isArabic ? 'إعادة المحاولة' : 'Retry')),
            ],
          ],
        ),
      ),
    );
  }
}

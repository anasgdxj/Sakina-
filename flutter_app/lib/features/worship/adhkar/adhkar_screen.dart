import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/bridge/android_native_bridge.dart';
import '../../../data/islamic_library_catalog.dart';
import '../../../design/sakeenah_v4_tokens.dart';

class SakeenahAdhkarScreen extends StatefulWidget {
  final SakeenahV4Palette palette;
  final bool isArabic;
  final String initialCategory;

  const SakeenahAdhkarScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    this.initialCategory = 'ALL',
  });

  @override
  State<SakeenahAdhkarScreen> createState() => _SakeenahAdhkarScreenState();
}

class _SakeenahAdhkarScreenState extends State<SakeenahAdhkarScreen> {
  static const _counterPrefix = 'sakeenah_v4_dhikr_count_';
  static const _favoritesKey = 'sakeenah_v4_dhikr_favorites';

  IslamicLibraryCatalog? _catalog;
  final Set<String> _favoriteIds = <String>{};
  List<Map<String, dynamic>> _personalDhikrs = const [];
  final Map<String, int> _counts = {};
  String _category = 'ALL';
  bool _loading = true;
  bool _saving = false;
  bool _isTasbihMode = false;
  bool _tasbihPressed = false;
  int _tasbihCount = 0;
  int _tasbihTarget = 33;
  String? _error;
  int _lifetimeTotal = 0;

  bool get _isArabic => widget.isArabic;
  SakeenahV4Palette get _palette => widget.palette;

  static const Map<String, (String, String)> _categories = {
    'ALL': ('الكل', 'All'),
    'FAVORITES': ('المفضلة', 'Favorites'),
    'MORNING': ('الصباح', 'Morning'),
    'EVENING': ('المساء', 'Evening'),
    'PRAYER': ('بعد الصلاة', 'After prayer'),
    'SLEEP': ('النوم', 'Sleep'),
    'TASBIH': ('التسبيح', 'Tasbih'),
    'ISTIGHFAR': ('الاستغفار', 'Istighfar'),
    'DUA': ('أدعية متنوعة', 'Duas'),
  };

  @override
  void initState() {
    super.initState();
    _category = _categories.containsKey(widget.initialCategory)
        ? widget.initialCategory
        : 'ALL';
    _isTasbihMode = widget.initialCategory == 'TASBIH';
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        IslamicLibraryCatalog.load(),
        AndroidNativeBridge.getCustomDhikrs(),
        SharedPreferences.getInstance(),
        AndroidNativeBridge.getPersonalProgressSnapshot(),
      ]);
      final catalog = results[0] as IslamicLibraryCatalog;
      final personal = results[1] as List<Map<String, dynamic>>;
      final preferences = results[2] as SharedPreferences;
      final progress = results[3] as Map<String, dynamic>;
      final favorites = preferences.getStringList(_favoritesKey)?.toSet() ?? <String>{};

      final counts = <String, int>{};
      for (final entry in catalog.adhkar) {
        counts[entry.id] = (preferences.getInt('$_counterPrefix${entry.id}') ?? 0)
            .clamp(0, 1000000)
            .toInt();
      }
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _personalDhikrs = personal;
        _favoriteIds
          ..clear()
          ..addAll(favorites);
        _counts
          ..clear()
          ..addAll(counts);
        _lifetimeTotal =
            ((progress['tasbihTotalCount'] as num?)?.toInt() ?? 0).clamp(0, 1 << 30).toInt();
        _tasbihCount = (preferences.getInt('sakeenah_tasbih_session_count') ?? 0)
            .clamp(0, 98)
            .toInt();
        _tasbihTarget =
            preferences.getInt('sakeenah_tasbih_session_target') == 99 ? 99 : 33;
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

  Future<void> _incrementTasbih() async {
    if (_saving) return;
    final completed = _tasbihCount + 1 >= _tasbihTarget;
    final nextCount = completed ? 0 : _tasbihCount + 1;
    final nextTotal = _lifetimeTotal + 1;
    setState(() {
      _saving = true;
      _tasbihCount = nextCount;
      _lifetimeTotal = nextTotal;
      _tasbihPressed = true;
    });

    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt('sakeenah_tasbih_session_count', nextCount);
      await preferences.setInt('sakeenah_tasbih_session_target', _tasbihTarget);
      try {
        await AndroidNativeBridge.saveTasbihTotalCount(nextTotal);
      } catch (_) {
        // The local counter remains authoritative when the platform bridge fails.
      }
      await AndroidNativeBridge.triggerTasbihHapticPulse(
        completed ? 'TARGET_COMPLETED' : 'SINGLE_TICK',
      );
    } catch (_) {
      try {
        await HapticFeedback.selectionClick();
      } catch (_) {}
      if (mounted) {
        _showMessage(
          _isArabic
              ? 'تعذّر حفظ العدّاد محلياً. حاول مرة أخرى.'
              : 'Could not save the counter locally. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _tasbihPressed = false;
        });
      }
    }
  }

  Future<void> _resetTasbih() async {
    if (_saving) return;
    setState(() => _tasbihCount = 0);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt('sakeenah_tasbih_session_count', 0);
    } catch (_) {
      if (mounted) {
        _showMessage(_isArabic ? 'تعذّر تصفير العدّاد.' : 'Could not reset the counter.');
      }
    }
  }

  Future<void> _setTasbihTarget(int target) async {
    if (target != 33 && target != 99) return;
    if (_tasbihTarget == target) return;
    setState(() {
      _tasbihTarget = target;
      _tasbihCount = 0;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt('sakeenah_tasbih_session_count', 0);
      await preferences.setInt('sakeenah_tasbih_session_target', target);
    } catch (_) {
      if (mounted) {
        _showMessage(_isArabic ? 'تعذّر حفظ هدف المسبحة.' : 'Could not save the tasbih target.');
      }
    }
  }

  Widget _tasbihPanel() {
    final palette = _palette;
    final progress = (_tasbihCount / _tasbihTarget).clamp(0.0, 1.0).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        Text(
          _isArabic ? 'حلقة الذكر' : 'Dhikr circle',
          textAlign: TextAlign.center,
          style: SakeenahV4Type.section(palette),
        ),
        const SizedBox(height: 6),
        Text(
          _isArabic ? 'اضغط الدائرة مع كل تسبيحة' : 'Tap once for each remembrance',
          textAlign: TextAlign.center,
          style: SakeenahV4Type.meta(palette),
        ),
        const SizedBox(height: 18),
        Center(
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment<int>(value: 33, label: Text(_isArabic ? '٣٣' : '33')),
              ButtonSegment<int>(value: 99, label: Text(_isArabic ? '٩٩' : '99')),
            ],
            selected: {_tasbihTarget},
            showSelectedIcon: false,
            onSelectionChanged: _saving
                ? null
                : (selection) {
                    if (selection.isNotEmpty) {
                      _setTasbihTarget(selection.first);
                    }
                  },
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: GestureDetector(
            onTap: _saving ? null : _incrementTasbih,
            onTapDown: (_) => setState(() => _tasbihPressed = true),
            onTapCancel: () => setState(() => _tasbihPressed = false),
            child: AnimatedScale(
              scale: _tasbihPressed ? 0.95 : 1,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutBack,
              child: Semantics(
                button: true,
                label: _isArabic ? 'زيادة عدّاد المسبحة' : 'Increment tasbih',
                child: SizedBox(
                  width: 238,
                  height: 238,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 4,
                          strokeCap: StrokeCap.round,
                          backgroundColor: palette.line,
                          valueColor: AlwaysStoppedAnimation<Color>(palette.copper),
                        ),
                      ),
                      Container(
                        width: 208,
                        height: 208,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: palette.surfaceRaised,
                          border: Border.all(color: palette.line),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _isArabic ? 'سبحان الله' : 'Subhan Allah',
                              style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              _tasbihCount.toString(),
                              style: TextStyle(
                                color: palette.copper,
                                fontSize: 52,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              (_isArabic ? 'من ' : 'of ') + _tasbihTarget.toString(),
                              style: SakeenahV4Type.meta(palette),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          _isArabic
              ? 'كل تسبيحة تُحفظ على هذا الجهاز. يكتمل الهدف عند ٣٣ أو ٩٩ مع تنبيه لمسي مميز.'
              : 'Each count is stored on this device. Completing 33 or 99 triggers a distinct haptic pulse.',
          textAlign: TextAlign.center,
          style: SakeenahV4Type.meta(palette),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _saving || _tasbihCount == 0 ? null : _resetTasbih,
          icon: const Icon(Icons.refresh_rounded, size: 17),
          label: Text(_isArabic ? 'تصفير الجولة' : 'Reset session'),
        ),
        const SizedBox(height: 8),
        Divider(height: 1, color: palette.line),
        const SizedBox(height: 14),
        _lifetimeCounter(),
      ],
    );
  }

  bool _matchesCategory(String category) {
    final value = category.trim().toUpperCase();
    return switch (_category) {
      'ALL' || 'FAVORITES' => true,
      'MORNING' => value == 'MORNING' || value == 'MORNING_EVENING',
      'EVENING' => value == 'EVENING' || value == 'MORNING_EVENING',
      'PRAYER' => value == 'PRAYER',
      'SLEEP' => value == 'SLEEP',
      'TASBIH' => value == 'TASBIH',
      'ISTIGHFAR' => value == 'ISTIGHFAR',
      'DUA' => value == 'DUA',
      _ => true,
    };
  }

  Future<void> _toggleFavorite(CuratedDhikrEntry entry) async {
    final next = Set<String>.from(_favoriteIds);
    if (!next.add(entry.id)) next.remove(entry.id);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setStringList(_favoritesKey, next.toList()..sort());
      if (!mounted) return;
      setState(() {
        _favoriteIds
          ..clear()
          ..addAll(next);
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_isArabic ? 'تعذّر حفظ المفضلة.' : 'Could not save favorites.')),
        );
      }
    }
  }

  Future<void> _incrementCurated(CuratedDhikrEntry entry) async {
    if (_saving) return;
    final nextCount = (_counts[entry.id] ?? 0) + 1;
    final nextTotal = _lifetimeTotal + 1;
    setState(() {
      _saving = true;
      _counts[entry.id] = nextCount;
      _lifetimeTotal = nextTotal;
    });
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt('$_counterPrefix${entry.id}', nextCount);
      await AndroidNativeBridge.saveTasbihTotalCount(nextTotal);
      await AndroidNativeBridge.triggerTasbihHapticPulse(
        nextCount % 100 == 0
            ? 'TARGET_COMPLETED'
            : nextCount % 33 == 0
                ? 'MILESTONE_33'
                : 'SINGLE_TICK',
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(_isArabic ? 'تم تحديث العداد محلياً؛ لم يتسنّ مزامنة الإجمالي.' : 'Counter updated locally; lifetime total could not sync.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _incrementPersonal(Map<String, dynamic> item) async {
    if (_saving) return;
    final id = item['id']?.toString();
    if (id == null || id.isEmpty) return;
    setState(() => _saving = true);
    try {
      final rows = await AndroidNativeBridge.incrementCustomDhikr(id);
      final total = await AndroidNativeBridge.getPersonalProgressSnapshot();
      if (!mounted) return;
      setState(() {
        _personalDhikrs = rows;
        _lifetimeTotal =
            ((total['tasbihTotalCount'] as num?)?.toInt() ?? (_lifetimeTotal + 1))
                .clamp(0, 1 << 30);
      });
    } catch (_) {
      if (mounted) _showMessage(_isArabic ? 'تعذّر تحديث الذكر الشخصي.' : 'Could not update this personal dhikr.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addPersonalDhikr() async {
    final textController = TextEditingController();
    final sourceController = TextEditingController();
    final targetController = TextEditingController(text: '33');
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _palette.surfaceRaised,
        title: Text(_isArabic ? 'ذكر شخصي' : 'Personal dhikr'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: textController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _isArabic ? 'نص الذكر' : 'Dhikr text',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sourceController,
                decoration: InputDecoration(
                  labelText: _isArabic ? 'المصدر أو ملاحظتك' : 'Source or note',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: _isArabic ? 'العدد المستهدف' : 'Target count',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_isArabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    if (accepted != true) {
      textController.dispose();
      sourceController.dispose();
      targetController.dispose();
      return;
    }
    final textValue = textController.text.trim();
    final sourceValue = sourceController.text.trim();
    final target = int.tryParse(targetController.text.trim());
    textController.dispose();
    sourceController.dispose();
    targetController.dispose();
    if (textValue.isEmpty || target == null || target < 1 || target > 10000) {
      _showMessage(_isArabic ? 'أدخل نصاً صحيحاً وعدداً بين 1 و10000.' : 'Enter text and a target from 1 to 10,000.');
      return;
    }
    setState(() => _saving = true);
    try {
      final rows = await AndroidNativeBridge.addCustomDhikr(
        arabicText: textValue,
        sourceNote: sourceValue,
        targetCount: target,
      );
      if (!mounted) return;
      setState(() => _personalDhikrs = rows);
      _showMessage(_isArabic ? 'حُفظ الذكر في مساحتك الشخصية.' : 'Saved to your personal space.');
    } on PlatformException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Could not save this dhikr.');
    } catch (_) {
      if (mounted) _showMessage(_isArabic ? 'يتطلب حفظ الأذكار الشخصية تطبيق أندرويد.' : 'Saving personal adhkar requires the Android app.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _palette.isGlass ? Colors.transparent : _palette.canvas,
      body: SakeenahV4Backdrop(
        palette: _palette,
        child: SafeArea(child: _buildScreenContent()),
      ),
    );
  }

  Widget _buildScreenContent() {

    final palette = _palette;

    // The tasbih counter is self-contained and must remain usable even when
    // the separate adhkar catalogue or native progress bridge is unavailable.
    if (!_isTasbihMode && _loading) return _loadingView();
    if (!_isTasbihMode && _catalog == null) return _errorView();

    final entries = (_catalog?.adhkar ?? const <CuratedDhikrEntry>[])
        .where((entry) => _matchesCategory(entry.category))
        .where((entry) => _category != 'FAVORITES' || _favoriteIds.contains(entry.id))
        .toList(growable: false);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 25, 22, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isArabic ? 'الأذكار' : 'Adhkar',
                      style: SakeenahV4Type.display(palette),
                    ),
                  ),
                  _lifetimeCounter(),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                _isArabic
                    ? 'ذكرٌ حاضر، لا عدّاد يلهيك عن المعنى.'
                    : 'A present remembrance, not a counter that distracts from meaning.',
                style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: 25),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment<bool>(
                    value: false,
                    label: Text(_isArabic ? 'الأذكار' : 'Adhkar'),
                    icon: const Icon(Icons.spa_outlined),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text(_isArabic ? 'المسبحة' : 'Tasbih'),
                    icon: const Icon(Icons.radio_button_checked_rounded),
                  ),
                ],
                selected: {_isTasbihMode},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    setState(() => _isTasbihMode = selection.first);
                  }
                },
              ),
              const SizedBox(height: 18),
              if (_isTasbihMode) ...[
                _tasbihPanel(),
              ] else ...[
                _categoryStrip(),
                const SizedBox(height: 12),
                ...entries.map(_curatedRow),
                const SizedBox(height: 22),
                Divider(height: 1, color: palette.line),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isArabic ? 'أذكارك الشخصية' : 'Your personal dhikr',
                        style: SakeenahV4Type.section(palette).copyWith(fontSize: 17),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _saving ? null : _addPersonalDhikr,
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: Text(_isArabic ? 'إضافة' : 'Add'),
                    ),
                  ],
                ),
                if (_personalDhikrs.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 17),
                    child: Text(
                      _isArabic ? 'أضف ذكراً خاصاً بك أو هدفاً تتابعه.' : 'Add a personal remembrance or a goal you want to track.',
                      style: SakeenahV4Type.meta(palette),
                    ),
                  )
                else
                  ..._personalDhikrs.map(_personalRow),
              ],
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

  Widget _lifetimeCounter() {
    final palette = _palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          _lifetimeTotal.toString(),
          style: TextStyle(
            color: palette.copper,
            fontWeight: FontWeight.w800,
            fontSize: 19,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(_isArabic ? 'مجموع التسبيح' : 'Lifetime count', style: SakeenahV4Type.meta(palette)),
      ],
    );
  }

  Widget _categoryStrip() {
    final palette = _palette;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.entries.map((entry) {
          final selected = _category == entry.key;
          return Padding(
            padding: const EdgeInsetsDirectional.only(end: 18),
            child: InkWell(
              onTap: () => setState(() => _category = entry.key),
              child: Column(
                children: [
                  Text(
                    _isArabic ? entry.value.$1 : entry.value.$2,
                    style: SakeenahV4Type.meta(palette).copyWith(
                      color: selected ? palette.copper : palette.inkMuted,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: selected ? 18 : 4,
                    height: 2,
                    decoration: BoxDecoration(
                      color: selected ? palette.copper : palette.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }

  Widget _curatedRow(CuratedDhikrEntry entry) {
    final palette = _palette;
    final count = _counts[entry.id] ?? 0;
    final target = entry.defaultTarget;
    final progress = target > 0 ? (count / target).clamp(0.0, 1.0).toDouble() : 0.0;
    return InkWell(
      onTap: _saving ? null : () => _incrementCurated(entry),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 19),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: IconButton(
                tooltip: _favoriteIds.contains(entry.id)
                    ? (_isArabic ? 'إزالة من المفضلة' : 'Remove from favorites')
                    : (_isArabic ? 'إضافة إلى المفضلة' : 'Add to favorites'),
                onPressed: () => _toggleFavorite(entry),
                icon: Icon(
                  _favoriteIds.contains(entry.id) ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: _favoriteIds.contains(entry.id) ? palette.copper : palette.inkFaint,
                ),
              ),
            ),
            Text(
              entry.textArabic,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: SakeenahV4Type.quranText(palette).copyWith(fontSize: 25, height: 1.9),
            ),
            const SizedBox(height: 12),
            Text(
              entry.virtueArabic,
              textAlign: TextAlign.center,
              style: SakeenahV4Type.body(palette).copyWith(
                color: palette.inkMuted,
                fontSize: 12,
                height: 1.65,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              entry.sourceArabic,
              textAlign: TextAlign.center,
              style: SakeenahV4Type.meta(palette).copyWith(color: palette.mineral, fontSize: 10),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      value: progress,
                      backgroundColor: palette.line,
                      color: palette.copper,
                    ),
                  ),
                ),
                const SizedBox(width: 11),
                Text(
                  '$count / $target',
                  style: TextStyle(
                    color: palette.copper,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 9),
                Icon(Icons.add_circle_outline_rounded, color: palette.mineral, size: 19),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _personalRow(Map<String, dynamic> item) {
    final palette = _palette;
    final id = item['id']?.toString() ?? '';
    final text = item['arabicText']?.toString() ?? '';
    final source = item['sourceNote']?.toString() ?? '';
    final count = (item['currentCount'] as num?)?.toInt() ?? 0;
    final target = (item['targetCount'] as num?)?.toInt() ?? 1;
    final progress = target > 0 ? (count / target).clamp(0.0, 1.0).toDouble() : 0.0;
    return InkWell(
      onTap: _saving || id.isEmpty ? null : () => _incrementPersonal(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: SakeenahV4Type.quranText(palette).copyWith(fontSize: 22),
            ),
            if (source.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(source, textAlign: TextAlign.center, style: SakeenahV4Type.meta(palette)),
            ],
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 3,
                      backgroundColor: palette.line,
                      color: palette.mineral,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text('$count / $target', style: SakeenahV4Type.meta(palette)),
                const SizedBox(width: 8),
                Icon(Icons.add_circle_outline_rounded, size: 17, color: palette.mineral),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingView() => Center(
        child: SizedBox(
          width: 40,
          child: LinearProgressIndicator(
            minHeight: 2,
            backgroundColor: _palette.line,
            color: _palette.copper,
          ),
        ),
      );

  Widget _errorView() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isArabic ? 'تعذّر فتح الأذكار' : 'Adhkar could not be opened',
                style: SakeenahV4Type.section(_palette),
              ),
              const SizedBox(height: 10),
              Text(_error ?? '', textAlign: TextAlign.center, style: SakeenahV4Type.meta(_palette)),
              TextButton(onPressed: _load, child: Text(_isArabic ? 'إعادة المحاولة' : 'Retry')),
            ],
          ),
        ),
      );
}

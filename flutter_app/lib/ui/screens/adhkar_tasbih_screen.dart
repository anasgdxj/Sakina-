import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../data/offline_corpus.dart';

class AdhkarTasbihScreen extends StatefulWidget {
  final SakeenahSanctuaryPalette palette;
  final bool isArabic;
  final int tasbihCount;
  final bool smartHapticsEnabled;
  final VoidCallback onIncrementTasbih;
  final VoidCallback onResetTasbih;

  const AdhkarTasbihScreen({
    super.key,
    required this.palette,
    required this.isArabic,
    required this.tasbihCount,
    required this.smartHapticsEnabled,
    required this.onIncrementTasbih,
    required this.onResetTasbih,
  });

  @override
  State<AdhkarTasbihScreen> createState() => _AdhkarTasbihScreenState();
}

class _AdhkarTasbihScreenState extends State<AdhkarTasbihScreen> {
  String _selectedCategory = 'ALL';
  int _target = 33;
  int _rippleSeed = 0;
  bool _customDhikrsLoading = true;
  bool _customDhikrsSaving = false;
  bool _showFavoritesOnly = false;
  List<Map<String, dynamic>> _customDhikrs = const [];
  List<Map<String, dynamic>> _dhikrBookmarks = const [];

  @override
  void initState() {
    super.initState();
    _loadPersonalDhikrs();
    _loadDhikrBookmarks();
  }

  Future<void> _loadPersonalDhikrs() async {
    try {
      final rows = await AndroidNativeBridge.getCustomDhikrs();
      if (!mounted) return;
      setState(() {
        _customDhikrs = rows;
        _customDhikrsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _customDhikrsLoading = false);
    }
  }

  Future<void> _loadDhikrBookmarks() async {
    try {
      final rows = await AndroidNativeBridge.getDhikrBookmarks();
      if (!mounted) return;
      setState(() => _dhikrBookmarks = rows);
    } catch (_) {}
  }

  Set<String> get _favoriteDhikrIds => _dhikrBookmarks
      .map((item) => item['referenceId']?.toString() ?? '')
      .where((id) => id.isNotEmpty)
      .toSet();

  Future<void> _openAddCustomDhikrDialog() async {
    final textController = TextEditingController();
    final sourceController = TextEditingController();
    final targetController = TextEditingController(text: '33');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.isArabic ? 'إضافة ذكر شخصي' : 'Add a personal dhikr'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: textController,
                maxLength: 400,
                maxLines: 3,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'نص الذكر' : 'Dhikr text',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: sourceController,
                maxLength: 200,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'ملاحظة أو مصدر (اختياري)' : 'Note or source (optional)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: targetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: widget.isArabic ? 'الهدف' : 'Target',
                  helperText: widget.isArabic ? 'من 1 إلى 10000' : 'From 1 to 10,000',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(widget.isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(widget.isArabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    final text = textController.text.trim();
    final source = sourceController.text.trim();
    final target = int.tryParse(targetController.text.trim());
    textController.dispose();
    sourceController.dispose();
    targetController.dispose();
    if (confirmed != true) return;
    if (text.isEmpty || text.length > 400 || source.length > 200 || target == null || target < 1 || target > 10000) {
      _showMessage(widget.isArabic ? 'تحقق من النص والهدف (1–10000).' : 'Check the text and target (1–10,000).');
      return;
    }
    setState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.addCustomDhikr(
        arabicText: text,
        sourceNote: source,
        targetCount: target,
      );
      if (mounted) setState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر حفظ الذكر الشخصي.' : 'Could not save this personal dhikr.');
    } finally {
      if (mounted) setState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _incrementPersonalDhikr(Map<String, dynamic> dhikr) async {
    if (_customDhikrsSaving) return;
    final current = (dhikr['currentCount'] as num?)?.toInt() ?? 0;
    final target = (dhikr['targetCount'] as num?)?.toInt() ?? 33;
    if (widget.smartHapticsEnabled) {
      unawaited(_triggerHaptic((current + 1) % target == 0 ? 'TARGET_COMPLETED' : 'SINGLE_TICK'));
    }
    setState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.incrementCustomDhikr(dhikr['id'].toString());
      if (mounted) setState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر تحديث عدّاد الذكر.' : 'Could not update this dhikr counter.');
    } finally {
      if (mounted) setState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _deletePersonalDhikr(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(widget.isArabic ? 'حذف الذكر؟' : 'Delete this dhikr?'),
        content: Text(widget.isArabic ? 'سيُحذف الذكر وعدّاده من هذا الجهاز.' : 'This dhikr and its counter will be deleted from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text(widget.isArabic ? 'إلغاء' : 'Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(widget.isArabic ? 'حذف' : 'Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _customDhikrsSaving = true);
    try {
      final rows = await AndroidNativeBridge.deleteCustomDhikr(id);
      if (mounted) setState(() => _customDhikrs = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر حذف الذكر.' : 'Could not delete this dhikr.');
    } finally {
      if (mounted) setState(() => _customDhikrsSaving = false);
    }
  }

  Future<void> _toggleDhikrBookmark(OfflineDhikr dhikr) async {
    if (_customDhikrsSaving) return;
    Map<String, dynamic>? existing;
    for (final item in _dhikrBookmarks) {
      if (item['referenceId']?.toString() == dhikr.id) {
        existing = item;
        break;
      }
    }
    setState(() => _customDhikrsSaving = true);
    try {
      final rows = existing == null
          ? await AndroidNativeBridge.addDhikrBookmark(
              referenceId: dhikr.id,
              title: dhikr.titleAr,
              subtitle: dhikr.arabicText,
            )
          : await AndroidNativeBridge.deleteDhikrBookmark(existing['id'].toString());
      if (mounted) setState(() => _dhikrBookmarks = rows);
    } catch (_) {
      _showMessage(widget.isArabic ? 'تعذّر تحديث المفضلة.' : 'Could not update saved adhkar.');
    } finally {
      if (mounted) setState(() => _customDhikrsSaving = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _handleTasbihTap() {
    if (widget.smartHapticsEnabled) {
      final nextCount = widget.tasbihCount + 1;
      final kind = nextCount % _target == 0
          ? 'TARGET_COMPLETED'
          : nextCount % 33 == 0
              ? 'MILESTONE_33'
              : 'SINGLE_TICK';
      unawaited(_triggerHaptic(kind));
    }
    setState(() => _rippleSeed++);
    widget.onIncrementTasbih();
  }

  Future<void> _triggerHaptic(String kind) async {
    try {
      final handled = await AndroidNativeBridge.triggerTasbihHapticPulse(kind);
      if (!handled) await HapticFeedback.lightImpact();
    } catch (_) {
      await HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final filtered = _showFavoritesOnly
        ? SakeenahOfflineCorpus.verifiedAdhkar.where((d) => _favoriteDhikrIds.contains(d.id)).toList()
        : _selectedCategory == 'ALL'
            ? SakeenahOfflineCorpus.verifiedAdhkar
            : SakeenahOfflineCorpus.verifiedAdhkar.where((d) => d.category == _selectedCategory).toList();
    final progress = (widget.tasbihCount % _target) / _target;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
      children: [
        SwissSectionBar(
          palette: palette,
          indexCode: '04',
          title: widget.isArabic ? 'الأذكار والمسبحة اللمسية' : 'Adhkar & Tactile Tasbih',
          subtitle: widget.isArabic ? 'مساحة طينية صامتة وأذكار موثقة أوفلاين' : 'Silent Clay Canvas • Verified Adhkar',
        ),
        const SizedBox(height: 16),

        // اللوحة الطينية اللمسية الصامتة (النقر في أي موضع داخل اللوحة يسبّح مع موجة ناعمة)
        GestureDetector(
          onTap: _handleTasbihTap,
          child: Container(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: palette.hairline, width: 0.9),
              gradient: RadialGradient(
                radius: 1.1,
                colors: [palette.glowCenter, palette.surface],
              ),
            ),
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SanctuaryPill(
                      palette: palette,
                      label: widget.isArabic ? 'المس اللوحة للتسبيح' : 'Tap surface to count',
                      accentCarmine: true,
                    ),
                    Row(
                      children: [
                        InkWell(
                          onTap: () {
                            const targets = [33, 99, 100];
                            setState(() => _target = targets[(targets.indexOf(_target) + 1) % targets.length]);
                          },
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Text(
                              '$_target',
                              style: TextStyle(
                                color: palette.terracotta,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: widget.onResetTasbih,
                          icon: Icon(Icons.refresh_rounded, color: palette.inkMuted, size: 20),
                          tooltip: widget.isArabic ? 'تصفير' : 'Reset',
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // عداد التموج الحبري اللمسي
                TweenAnimationBuilder<double>(
                  key: ValueKey(_rippleSeed),
                  tween: Tween(begin: 0.94, end: 1.0),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
                  child: Container(
                    width: 152,
                    height: 152,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.terracotta.withValues(alpha: 0.35), width: 1.2),
                      color: palette.terracottaSoft,
                    ),
                    child: Center(
                      child: Text(
                        '${widget.tasbihCount}',
                        style: TextStyle(
                          color: palette.ink,
                          fontSize: 54,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: palette.hairline,
                    color: palette.carmine,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // فلاتر الأذكار
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              ('ALL', widget.isArabic ? 'الكل' : 'All'),
              ('MORNING', widget.isArabic ? 'الصباح' : 'Morning'),
              ('EVENING', widget.isArabic ? 'المساء' : 'Evening'),
              ('POST_PRAYER', widget.isArabic ? 'بعد الصلاة' : 'Post-Prayer'),
              ('FAVORITES', widget.isArabic ? 'المفضلة' : 'Saved'),
            ].map((cat) {
              final selected = _selectedCategory == cat.$1;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  selected: selected,
                  selectedColor: palette.celestial,
                  backgroundColor: palette.surface,
                  side: BorderSide(color: selected ? palette.celestial : palette.hairline, width: 0.8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  label: Text(
                    cat.$2,
                    style: TextStyle(
                      color: selected ? (palette.isDark ? palette.canvas : Colors.white) : palette.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  onSelected: (_) => setState(() {
                    _showFavoritesOnly = cat.$1 == 'FAVORITES';
                    _selectedCategory = _showFavoritesOnly ? 'ALL' : cat.$1;
                  }),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 14),

        Row(
          children: [
            Expanded(
              child: Text(
                widget.isArabic ? 'أذكاري الشخصية' : 'My personal adhkar',
                style: TextStyle(color: palette.ink, fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ),
            TextButton.icon(
              onPressed: _customDhikrsSaving ? null : _openAddCustomDhikrDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(widget.isArabic ? 'إضافة ذكر' : 'Add dhikr'),
            ),
          ],
        ),
        if (_customDhikrsLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_customDhikrs.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              widget.isArabic ? 'لم تضف أذكاراً شخصية بعد.' : 'No personal adhkar yet.',
              style: TextStyle(color: palette.inkMuted, fontSize: 12),
            ),
          )
        else
          ..._customDhikrs.map((dhikr) {
            final current = (dhikr['currentCount'] as num?)?.toInt() ?? 0;
            final target = (dhikr['targetCount'] as num?)?.toInt() ?? 33;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Material(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: _customDhikrsSaving ? null : () => _incrementPersonalDhikr(dhikr),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.hairline),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dhikr['arabicText']?.toString() ?? '',
                                textDirection: TextDirection.rtl,
                                style: TextStyle(color: palette.ink, fontSize: 18, height: 1.7, fontWeight: FontWeight.w700),
                              ),
                              if ((dhikr['sourceNote']?.toString() ?? '').isNotEmpty)
                                Text(dhikr['sourceNote'].toString(), style: TextStyle(color: palette.inkMuted, fontSize: 11)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('$current / $target', style: TextStyle(color: palette.terracotta, fontWeight: FontWeight.w900)),
                            IconButton(
                              tooltip: widget.isArabic ? 'حذف الذكر' : 'Delete dhikr',
                              onPressed: _customDhikrsSaving ? null : () => _deletePersonalDhikr(dhikr['id'].toString()),
                              icon: Icon(Icons.delete_outline_rounded, color: palette.inkMuted, size: 19),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        if (_showFavoritesOnly && filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              widget.isArabic ? 'لا توجد أذكار محفوظة في المفضلة بعد.' : 'No saved adhkar yet.',
              style: TextStyle(color: palette.inkMuted, fontSize: 12),
            ),
          ),
        const SizedBox(height: 14),

        // قائمة الأذكار الموثقة بتصميم سويسري صافي
        ...filtered.map(
          (dhikr) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SanctuaryCanvasBlock(
              palette: palette,
              elevated: true,
              hasSwissCarmineRule: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          widget.isArabic ? dhikr.titleAr : dhikr.titleEn,
                          style: TextStyle(
                            color: palette.terracotta,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: widget.isArabic ? 'حفظ في المفضلة' : 'Save to favorites',
                        onPressed: _customDhikrsSaving ? null : () => _toggleDhikrBookmark(dhikr),
                        icon: Icon(
                          _favoriteDhikrIds.contains(dhikr.id) ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
                          size: 18,
                          color: _favoriteDhikrIds.contains(dhikr.id) ? palette.terracotta : palette.inkMuted,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => AndroidNativeBridge.shareLocalNoteOrFile(
                          title: dhikr.titleAr,
                          content: '${dhikr.arabicText}\n[${dhikr.sourceCitation}]',
                        ),
                        icon: Icon(Icons.ios_share_rounded, size: 18, color: palette.inkMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dhikr.arabicText,
                    style: TextStyle(color: palette.ink, fontSize: 19, height: 1.8),
                  ),
                  const SizedBox(height: 10),
                  SwissHairline(palette: palette),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        dhikr.sourceCitation,
                        style: TextStyle(color: palette.inkSubtle, fontSize: 11.5),
                      ),
                      SanctuaryPill(palette: palette, label: '${dhikr.recommendedCount}x'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

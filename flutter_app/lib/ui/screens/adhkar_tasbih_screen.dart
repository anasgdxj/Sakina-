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
    final filtered = _selectedCategory == 'ALL'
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
                  onSelected: (_) => setState(() => _selectedCategory = cat.$1),
                ),
              );
            }).toList(),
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

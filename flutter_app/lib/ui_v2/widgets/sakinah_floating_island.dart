import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/sakinah_v2_controller.dart';
import 'sakinah_modal_sheet.dart';

class _IslandStyle {
  final int id;
  final String name;
  final String englishName;
  final String category;
  final String location;
  final String benefit;
  final IconData icon;

  const _IslandStyle({
    required this.id,
    required this.name,
    required this.englishName,
    required this.category,
    required this.location,
    required this.benefit,
    required this.icon,
  });
}

/// All 30 dhikr presentation styles from the user's Floating Azkar Lab.
/// Every style is free. This is an in-app overlay and never draws over other apps.
class SakinahFloatingIsland extends StatefulWidget {
  final SakinahV2Controller controller;

  const SakinahFloatingIsland({
    super.key,
    required this.controller,
  });

  @override
  State<SakinahFloatingIsland> createState() => _SakinahFloatingIslandState();
}

class _SakinahFloatingIslandState extends State<SakinahFloatingIsland> {
  static const _stylePreferenceKey = 'sakinah_floating_island_style_v1';

  static const List<String> _adhkar = [
    'سبحان الله',
    'الحمد لله',
    'الله أكبر',
    'لا إله إلا الله',
    'أستغفر الله',
    'سبحان الله وبحمده',
    'لا حول ولا قوة إلا بالله',
    'اللهم صلِّ على محمد',
  ];

  static const List<_IslandStyle> _styles = [
    _IslandStyle(id: 1, name: 'الشريط العلوي المنزلق', englishName: 'Banner / Toast', category: 'كلاسيكي', location: 'أعلى الشاشة', benefit: 'تذكير سريع غير مزعج', icon: Icons.notifications_none_rounded),
    _IslandStyle(id: 2, name: 'الفقاعة العائمة', englishName: 'Floating Bubble', category: 'كلاسيكي', location: 'طرف الشاشة', benefit: 'تفتح وتغلق بلمسة', icon: Icons.chat_bubble_outline_rounded),
    _IslandStyle(id: 3, name: 'الحبة الزجاجية الضبابية', englishName: 'Glassmorphic Pill', category: 'كلاسيكي', location: 'أسفل الشاشة', benefit: 'كبسولة زجاجية هادئة', icon: Icons.blur_on_rounded),
    _IslandStyle(id: 4, name: 'البطاقة المنبثقة', englishName: 'Floating Card', category: 'كلاسيكي', location: 'أسفل المنتصف', benefit: 'مناسبة للأذكار الطويلة', icon: Icons.web_asset_rounded),
    _IslandStyle(id: 5, name: 'الذكر المتدرج التلاشي', englishName: 'Fade In / Fade Out', category: 'كلاسيكي', location: 'الزاوية العلوية', benefit: 'نص خفيف بلا إطار', icon: Icons.blur_linear_rounded),
    _IslandStyle(id: 6, name: 'النص المتحرك الشريطي', englishName: 'Marquee Ticker', category: 'كلاسيكي', location: 'أعلى المحتوى', benefit: 'شريط نحيف قليل الارتفاع', icon: Icons.swap_horiz_rounded),
    _IslandStyle(id: 7, name: 'النافذة المصغرة الجانبية', englishName: 'Edge Peek', category: 'كلاسيكي', location: 'الحافة اليمنى', benefit: 'تظهر عند الطلب', icon: Icons.chevron_left_rounded),
    _IslandStyle(id: 8, name: 'عداد التسبيح العائم', englishName: 'Floating Counter', category: 'كلاسيكي', location: 'أسفل المنتصف', benefit: 'تسبيح مباشر وعدّاد مشترك', icon: Icons.add_circle_outline_rounded),
    _IslandStyle(id: 9, name: 'الإشعار الصوتي المرئي', englishName: 'Audio Visual Wave', category: 'كلاسيكي', location: 'أعلى الشاشة', benefit: 'موجات مرئية بجانب الذكر', icon: Icons.graphic_eq_rounded),
    _IslandStyle(id: 10, name: 'الجزيرة التفاعلية', englishName: 'Dynamic Island', category: 'كلاسيكي', location: 'أعلى منتصف الشاشة', benefit: 'كبسولة مستوحاة من الجزيرة', icon: Icons.tablet_android_rounded),
    _IslandStyle(id: 11, name: 'توقيع الزاوية الثابت', englishName: 'Subtle Corner Stamp', category: 'كلاسيكي', location: 'الزاوية العلوية', benefit: 'تذكير شفاف دائم', icon: Icons.bookmark_border_rounded),
    _IslandStyle(id: 12, name: 'السحابة المنبثقة الصاعدة', englishName: 'Thought Cloud', category: 'كلاسيكي', location: 'أسفل الشاشة', benefit: 'فقاعة لطيفة عائمة', icon: Icons.cloud_queue_rounded),
    _IslandStyle(id: 13, name: 'البطاقة المزدوجة', englishName: 'Dual Action Card', category: 'كلاسيكي', location: 'أسفل الشاشة', benefit: 'سبّحت ونسخ بإجراءين', icon: Icons.library_add_check_rounded),
    _IslandStyle(id: 14, name: 'الومضة اللطيفة عند الفتح', englishName: 'Unlock Flash', category: 'كلاسيكي', location: 'منتصف الشاشة', benefit: 'ظهور لطيف ومؤقت داخل التطبيق', icon: Icons.wb_sunny_outlined),
    _IslandStyle(id: 15, name: 'الوضع الليلي الخافت', englishName: 'Ambient Glow', category: 'كلاسيكي', location: 'منتصف الشاشة', benefit: 'إضاءة منخفضة للقراءة الليلية', icon: Icons.nightlight_round),
    _IslandStyle(id: 16, name: 'الحواف المضيئة التفاعلية', englishName: 'Edge Breathing Glow', category: 'ذكي', location: 'محيط إطار التطبيق', benefit: 'توهج محيطي دون بطاقة كبيرة', icon: Icons.wb_twilight_rounded),
    _IslandStyle(id: 17, name: 'شريط الحالة الذكي', englishName: 'Status Bar Whisper', category: 'ذكي', location: 'أسفل شريط الحالة', benefit: 'استغلال المساحة العلوية', icon: Icons.segment_rounded),
    _IslandStyle(id: 18, name: 'الكبسولة القابلة للتمدد', englishName: 'Morphing Notch', category: 'ذكي', location: 'أعلى منتصف الشاشة', benefit: 'كبسولة مع مؤشر تقدم', icon: Icons.donut_large_rounded),
    _IslandStyle(id: 19, name: 'الشريط الرأسي الجانبي', englishName: 'Vertical Side Ticker', category: 'ذكي', location: 'الحافة اليمنى', benefit: 'عرض عمودي نحيف', icon: Icons.swap_vert_rounded),
    _IslandStyle(id: 20, name: 'الملتصق بلوحة المفاتيح', englishName: 'Keyboard Docked Strip', category: 'ذكي', location: 'أسفل مساحة المحتوى', benefit: 'شريط ذكر مع تسبيح سريع', icon: Icons.keyboard_alt_outlined),
    _IslandStyle(id: 21, name: 'شريط الإيماءات السفلي', englishName: 'Gesture Bar Halo', category: 'ذكي', location: 'أسفل الشاشة', benefit: 'هالة خافتة قرب الحافة', icon: Icons.horizontal_rule_rounded),
    _IslandStyle(id: 22, name: 'الظهور التكيّفي بالسياق', englishName: 'Context Aware', category: 'ذكي', location: 'أعلى المحتوى', benefit: 'نمط مدمج يتجنب ازدحام المحتوى', icon: Icons.auto_awesome_rounded),
    _IslandStyle(id: 23, name: 'الفقاعة المغناطيسية الشفافة', englishName: 'Magnetic Translucent Orb', category: 'ذكي', location: 'الحافة اليسرى', benefit: 'نقطة صغيرة تتمدد عند اللمس', icon: Icons.radio_button_unchecked_rounded),
    _IslandStyle(id: 24, name: 'العلامة المائية المتنفسة', englishName: 'Breathing Watermark', category: 'ذكي', location: 'وسط الشاشة', benefit: 'تذكير شفاف لا يغطي المحتوى', icon: Icons.water_drop_outlined),
    _IslandStyle(id: 25, name: 'الخيط الزمني الليزري', englishName: 'Ambient Progress Line', category: 'ذكي', location: 'أعلى الشاشة', benefit: 'خط ضوئي رفيع', icon: Icons.horizontal_rule_rounded),
    _IslandStyle(id: 26, name: 'خط الأفق المتموج', englishName: 'Horizon Wave Line', category: 'ابتكاري', location: 'أسفل الشاشة', benefit: 'موجة هادئة مع الذكر', icon: Icons.waves_rounded),
    _IslandStyle(id: 27, name: 'البطاقة ثلاثية الأبعاد', englishName: '3D Glass Tilt Card', category: 'ابتكاري', location: 'منتصف الشاشة', benefit: 'بطاقة زجاجية بميل بصري', icon: Icons.view_in_ar_rounded),
    _IslandStyle(id: 28, name: 'الجسر العلوي المنقسم', englishName: 'Split Top Bridge', category: 'ابتكاري', location: 'جانبا أعلى الشاشة', benefit: 'توزيع الذكر حول الكاميرا', icon: Icons.call_split_rounded),
    _IslandStyle(id: 29, name: 'الإيقاع الضوئي النابض', englishName: 'Ambient Aura Pulse', category: 'ابتكاري', location: 'أعلى منتصف الشاشة', benefit: 'هالة ضوئية ناعمة', icon: Icons.blur_circular_rounded),
    _IslandStyle(id: 30, name: 'الدائرة الزمنية الكونية', englishName: 'Orbital Ring Reminder', category: 'ابتكاري', location: 'أعلى اليمين', benefit: 'حلقة مدارية قابلة للفتح', icon: Icons.album_outlined),
  ];

  int _dhikrIndex = 0;
  int _styleId = 10;
  bool _expanded = false;
  bool _orbExpanded = false;
  bool _edgeExpanded = false;

  _IslandStyle get _style => _styles[_styleId - 1];
  String get _dhikr => _adhkar[_dhikrIndex];

  @override
  void initState() {
    super.initState();
    _loadStyle();
  }

  Future<void> _loadStyle() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getInt(_stylePreferenceKey);
    if (!mounted || saved == null || saved < 1 || saved > _styles.length) return;
    setState(() => _styleId = saved);
  }

  Future<void> _selectStyle(_IslandStyle style) async {
    setState(() {
      _styleId = style.id;
      _expanded = false;
      _orbExpanded = false;
      _edgeExpanded = false;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_stylePreferenceKey, style.id);
  }

  void _nextDhikr() => setState(() => _dhikrIndex = (_dhikrIndex + 1) % _adhkar.length);
  void _previousDhikr() => setState(() => _dhikrIndex = (_dhikrIndex - 1 + _adhkar.length) % _adhkar.length);

  Future<void> _copyDhikr() async {
    await Clipboard.setData(ClipboardData(text: _dhikr));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('نُسخ الذكر')),
    );
  }

  void _openStylePicker() {
    SakinahModalSheet.show<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (sheetContext) {
        final colors = Theme.of(sheetContext).colorScheme;
        return SizedBox(
          height: math.min(MediaQuery.sizeOf(sheetContext).height * 0.88, 760.0),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(width: 42, height: 4, decoration: BoxDecoration(color: colors.onSurface.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(9))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Row(
                  children: [
                    Icon(Icons.auto_awesome_rounded, color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('أنماط الأذكار العائمة', style: TextStyle(color: colors.onSurface, fontWeight: FontWeight.w800, fontSize: 17)),
                          Text('30 نمطاً • جميعها مجانية', style: TextStyle(color: colors.onSurface.withValues(alpha: 0.62), fontSize: 12)),
                        ],
                      ),
                    ),
                    IconButton(onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close_rounded)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    for (final category in const ['كلاسيكي', 'ذكي', 'ابتكاري']) ...[
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(4, 14, 4, 8),
                        child: Text(
                          category == 'كلاسيكي' ? 'الكلاسيكية • 15 نمطاً' : category == 'ذكي' ? 'الذكية • 10 أنماط' : 'الابتكارية • 5 أنماط',
                          style: TextStyle(color: colors.primary, fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                      ),
                      for (final item in _styles.where((s) => s.category == category))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Material(
                            color: item.id == _styleId ? colors.primary.withValues(alpha: 0.11) : colors.surfaceContainerHighest.withValues(alpha: 0.42),
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              key: ValueKey('sakinah-style-${item.id}'),
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _selectStyle(item);
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(color: colors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
                                      child: Icon(item.icon, color: colors.primary, size: 18),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                            '${item.id}. ${item.name}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: colors.onSurface, fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                                          Text(
                            '${item.englishName} • ${item.location}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: colors.onSurface.withValues(alpha: 0.58), fontSize: 10.5),
                          ),
                                        ],
                                      ),
                                    ),
                                    Text('مجاني', style: TextStyle(color: colors.primary, fontWeight: FontWeight.w700, fontSize: 10)),
                                    if (item.id == _styleId) ...[
                                      const SizedBox(width: 6),
                                      Icon(Icons.check_circle_rounded, color: colors.primary, size: 17),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final colors = Theme.of(context).colorScheme;
        return Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            _buildSelectedStyle(context, colors),
            Positioned(
              bottom: MediaQuery.paddingOf(context).bottom + 8,
              right: 12,
              child: Material(
                color: colors.surface.withValues(alpha: 0.86),
                shape: const CircleBorder(),
                child: IconButton(
                  key: const ValueKey('sakinah-island-controls'),
                  tooltip: 'أنماط الأذكار',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: Icon(Icons.tune_rounded, color: colors.primary, size: 19),
                ),
              ),
            ),
            if (_expanded) _buildControlPanel(context, colors),
          ],
        );
      },
    );
  }

  Widget _buildSelectedStyle(BuildContext context, ColorScheme colors) {
    final top = MediaQuery.paddingOf(context).top + 5.0;
    final bottom = MediaQuery.paddingOf(context).bottom + 76.0;
    final textColor = colors.onSurface;
    final accent = colors.primary;
    final darkGlass = colors.surface.withValues(alpha: 0.88);
    final shadow = BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 24, offset: const Offset(0, 8));
    final chip = (Widget child, {EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 15, vertical: 10), double radius = 22}) => Container(
      padding: padding,
      decoration: BoxDecoration(
        color: darkGlass,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
        boxShadow: [shadow],
      ),
      child: child,
    );
    final tap = (Widget child, {VoidCallback? onTap}) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap ?? () => setState(() => _expanded = true),
      child: child,
    );
    final text = Text(_dhikr, textAlign: TextAlign.center, style: TextStyle(color: textColor, fontSize: 13, height: 1.55, fontWeight: FontWeight.w700));

    switch (_styleId) {
      case 1:
        return Positioned(top: top, left: 18, right: 18, child: Center(child: tap(chip(Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.notifications_active_outlined, color: accent, size: 17), const SizedBox(width: 9), Flexible(child: text)])))));
      case 2:
        return Positioned(left: 8, top: MediaQuery.sizeOf(context).height * 0.42, child: tap(chip(Icon(Icons.nightlight_round, color: colors.onPrimary, size: 22), padding: const EdgeInsets.all(14), radius: 999), onTap: () => setState(() => _edgeExpanded = !_edgeExpanded)));
      case 3:
        return Positioned(bottom: bottom + 16, left: 24, right: 24, child: Center(child: tap(chip(Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.auto_awesome_rounded, color: accent, size: 15), const SizedBox(width: 8), Flexible(child: text)])))));
      case 4:
        return Positioned(bottom: bottom + 8, left: 18, right: 18, child: tap(chip(Column(mainAxisSize: MainAxisSize.min, children: [Row(children: [Icon(Icons.menu_book_rounded, color: accent, size: 16), const SizedBox(width: 7), Text('ذِكر اليوم', style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w800))]), const SizedBox(height: 7), text, const SizedBox(height: 8), Text('اضغط لفتح أدوات الذكر', style: TextStyle(color: textColor.withValues(alpha: 0.55), fontSize: 10))]), padding: const EdgeInsets.all(15), radius: 20)));
      case 5:
        return Positioned(top: top + 18, right: 18, child: tap(AnimatedOpacity(opacity: 0.76, duration: const Duration(milliseconds: 900), child: SizedBox(width: 210, child: text))));
      case 6:
        return Positioned(top: top + 4, left: 0, right: 0, child: tap(Container(height: 36, alignment: Alignment.center, color: accent.withValues(alpha: 0.16), child: Text('$_dhikr     •     $_dhikr', maxLines: 1, overflow: TextOverflow.clip, style: TextStyle(color: accent, fontWeight: FontWeight.w800, fontSize: 11)))));
      case 7:
        return Positioned(right: 0, top: MediaQuery.sizeOf(context).height * 0.38, child: tap(AnimatedContainer(duration: const Duration(milliseconds: 250), width: _edgeExpanded ? 240 : 42, padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 14), decoration: BoxDecoration(color: darkGlass, borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)), border: Border.all(color: accent.withValues(alpha: 0.25)), boxShadow: [shadow]), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(_edgeExpanded ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, color: accent), if (_edgeExpanded) Flexible(child: text)])), onTap: () => setState(() => _edgeExpanded = !_edgeExpanded)));
      case 8:
        return Positioned(
          bottom: bottom + 6,
          left: 0,
          right: 0,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                chip(text, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7)),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: widget.controller.incrementTasbih,
                  child: Container(
                    width: 86,
                    height: 86,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [accent, accent.withValues(alpha: 0.62)]),
                      boxShadow: [shadow],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('${widget.controller.tasbihCount}', style: TextStyle(color: colors.onPrimary, fontWeight: FontWeight.w900, fontSize: 24)),
                        Text('سبّح', style: TextStyle(color: colors.onPrimary, fontSize: 10)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case 9:
        return Positioned(top: top + 8, left: 18, right: 18, child: tap(chip(Row(children: [Icon(Icons.graphic_eq_rounded, color: accent, size: 25), const SizedBox(width: 10), Expanded(child: text)]))));
      case 10:
        return Positioned(top: top, left: 0, right: 0, child: Center(child: tap(AnimatedContainer(duration: const Duration(milliseconds: 300), width: _expanded ? 330 : 270, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(30), border: Border.all(color: accent.withValues(alpha: 0.4)), boxShadow: [shadow]), child: Row(children: [Icon(Icons.mosque_rounded, color: accent, size: 16), const SizedBox(width: 9), Expanded(child: Text(_dhikr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800))), Container(width: 9, height: 9, decoration: BoxDecoration(color: accent.withValues(alpha: 0.6), shape: BoxShape.circle))])))));
      case 11:
        return Positioned(top: top + 14, left: 18, child: tap(Text(_dhikr, style: TextStyle(color: textColor.withValues(alpha: 0.48), fontSize: 10, fontWeight: FontWeight.w400))));
      case 12:
        return Positioned(bottom: bottom + 15, left: 24, right: 24, child: Center(child: tap(chip(Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.cloud_rounded, color: accent), const SizedBox(height: 5), text]), radius: 26))));
      case 13:
        return Positioned(
          bottom: bottom + 8,
          left: 18,
          right: 18,
          child: chip(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                text,
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: widget.controller.incrementTasbih,
                        icon: const Icon(Icons.check_rounded, size: 15),
                        label: const Text('سبّحت'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _copyDhikr,
                        icon: const Icon(Icons.copy_rounded, size: 15),
                        label: const Text('نسخ'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            radius: 20,
          ),
        );
      case 14:
        return Positioned(top: MediaQuery.sizeOf(context).height * 0.34, left: 24, right: 24, child: Center(child: tap(AnimatedContainer(duration: const Duration(milliseconds: 800), padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: accent.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.2), blurRadius: 34)]), child: text))));
      case 15:
        return Positioned(
          top: MediaQuery.sizeOf(context).height * 0.38,
          left: 22,
          right: 22,
          child: Center(
            child: tap(
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.42),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  _dhikr,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF9BE7D9),
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    shadows: [Shadow(color: accent.withValues(alpha: 0.4), blurRadius: 16)],
                  ),
                ),
              ),
            ),
          ),
        );
      case 16:
        return Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: accent.withValues(alpha: 0.7), width: 3),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.14), blurRadius: 18)],
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(top: top + 8),
                  child: chip(text, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6)),
                ),
              ),
            ),
          ),
        );
      case 17:
        return Positioned(top: top + 2, right: 84, child: tap(SizedBox(width: 190, child: Text('• $_dhikr', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w700)))));
      case 18:
        return Positioned(top: top, left: 0, right: 0, child: Center(child: tap(chip(Row(children: [SizedBox(width: 18, height: 18, child: CircularProgressIndicator(value: (widget.controller.tasbihCount % 33) / 33, strokeWidth: 2, color: accent, backgroundColor: accent.withValues(alpha: 0.12))), const SizedBox(width: 9), SizedBox(width: 210, child: Text(_dhikr, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)))]), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), radius: 26))));
      case 19:
        return Positioned(right: 3, top: top + 80, bottom: bottom + 80, child: tap(Container(width: 25, alignment: Alignment.center, decoration: BoxDecoration(color: accent.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(14)), child: RotatedBox(quarterTurns: 1, child: Text('$_dhikr   •   $_dhikr', maxLines: 1, overflow: TextOverflow.fade, style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w700))))));
      case 20:
        return Positioned(bottom: bottom + 8, left: 14, right: 14, child: chip(Row(children: [Expanded(child: Text(_dhikr, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: textColor, fontSize: 11, fontWeight: FontWeight.w700))), const SizedBox(width: 8), FilledButton.tonal(onPressed: widget.controller.incrementTasbih, child: Text('سبّح ${widget.controller.tasbihCount}'))]), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), radius: 14));
      case 21:
        return Positioned(bottom: MediaQuery.paddingOf(context).bottom + 6, left: 0, right: 0, child: Center(child: tap(Column(mainAxisSize: MainAxisSize.min, children: [Container(width: 128, height: 3, decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(9), boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.7), blurRadius: 12)])), const SizedBox(height: 5), SizedBox(width: 260, child: Text(_dhikr, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w700)))]))));
      case 22:
        return Positioned(
          bottom: bottom + 96,
          left: 28,
          right: 28,
          child: Center(
            child: tap(
              chip(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'تذكير سياقي',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    text,
                  ],
                ),
                radius: 18,
              ),
            ),
          ),
        ),
      case 23:
        return Positioned(left: 0, top: MediaQuery.sizeOf(context).height * 0.5, child: tap(AnimatedContainer(duration: const Duration(milliseconds: 250), width: _orbExpanded ? 240 : 42, padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: darkGlass, borderRadius: const BorderRadius.horizontal(right: Radius.circular(24)), border: Border.all(color: accent.withValues(alpha: 0.25)), boxShadow: [shadow]), child: Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 18, height: 18, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [accent, accent.withValues(alpha: 0.4)]))), if (_orbExpanded) ...[const SizedBox(width: 9), Flexible(child: text)]])), onTap: () => setState(() => _orbExpanded = !_orbExpanded)));
      case 24:
        return Positioned(top: MediaQuery.sizeOf(context).height * 0.46, left: 25, right: 25, child: IgnorePointer(child: Center(child: AnimatedOpacity(opacity: 0.52, duration: const Duration(milliseconds: 1200), child: Text(_dhikr, textAlign: TextAlign.center, style: TextStyle(color: accent, fontSize: 18, fontWeight: FontWeight.w800, shadows: [Shadow(color: accent.withValues(alpha: 0.35), blurRadius: 24)]))))));
      case 25:
        return Positioned(top: top, left: 0, right: 0, child: IgnorePointer(child: Column(mainAxisSize: MainAxisSize.min, children: [Container(height: 2, decoration: BoxDecoration(gradient: LinearGradient(colors: [accent.withValues(alpha: 0.15), accent, accent.withValues(alpha: 0.15)]), boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.5), blurRadius: 10)])), const SizedBox(height: 7), chip(text, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), radius: 12)])));
      case 26:
        return Positioned(
          bottom: bottom + 12,
          left: 12,
          right: 12,
          child: tap(
            chip(
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  text,
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 24,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: List.generate(
                        17,
                        (i) => Container(
                          width: 3,
                          height: 5 + (math.sin(i * 0.7).abs() * 18),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.45 + (i % 3) * 0.15),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              radius: 18,
            ),
          ),
        );
      case 27:
        return Positioned(top: MediaQuery.sizeOf(context).height * 0.38, left: 28, right: 28, child: Center(child: tap(Transform.rotate(angle: -0.025, child: chip(Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.auto_awesome_rounded, color: accent, size: 24), const SizedBox(height: 8), text, const SizedBox(height: 8), Container(width: 54, height: 2, decoration: BoxDecoration(gradient: LinearGradient(colors: [accent.withValues(alpha: 0.1), accent, accent.withValues(alpha: 0.1)])))]), padding: const EdgeInsets.all(22), radius: 25)))));
      case 28:
        final words = _dhikr.split(RegExp(r'\s+'));
        final mid = (words.length / 2).ceil();
        return Positioned(top: top + 6, left: 10, right: 10, child: Row(children: [Expanded(child: chip(Text(words.skip(mid).join(' ').isEmpty ? '•' : words.skip(mid).join(' '), textAlign: TextAlign.center, style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w700)), padding: const EdgeInsets.all(7), radius: 12)), const SizedBox(width: 62), Expanded(child: chip(Text(words.take(mid).join(' '), textAlign: TextAlign.center, style: TextStyle(color: accent, fontSize: 9, fontWeight: FontWeight.w700)), padding: const EdgeInsets.all(7), radius: 12))]));
      case 29:
        return Positioned(top: top + 28, left: 22, right: 22, child: Center(child: tap(Stack(alignment: Alignment.center, children: [Container(width: 220, height: 72, decoration: BoxDecoration(borderRadius: BorderRadius.circular(60), gradient: LinearGradient(colors: [accent.withValues(alpha: 0.18), Colors.amber.withValues(alpha: 0.12), accent.withValues(alpha: 0.18)]), boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 32)])), Padding(padding: const EdgeInsets.all(12), child: text)]))));
      case 30:
        return Positioned(top: top + 20, right: 14, child: tap(Row(mainAxisSize: MainAxisSize.min, children: [AnimatedContainer(duration: const Duration(milliseconds: 250), constraints: BoxConstraints(maxWidth: _orbExpanded ? 230 : 0), child: ClipRect(child: chip(text, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), radius: 15))), const SizedBox(width: 6), SizedBox(width: 44, height: 44, child: Stack(alignment: Alignment.center, children: [Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: accent.withValues(alpha: 0.8), width: 2))), Transform.rotate(angle: 0.8, child: Container(width: 29, height: 29, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.tealAccent.withValues(alpha: 0.8), width: 1.2)))), Container(width: 11, height: 11, decoration: BoxDecoration(shape: BoxShape.circle, color: accent, boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.7), blurRadius: 10)]))]))]), onTap: () => setState(() => _orbExpanded = !_orbExpanded)));
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildControlPanel(BuildContext context, ColorScheme colors) {
    return Positioned(
      left: 14,
      right: 14,
      bottom: MediaQuery.paddingOf(context).bottom + 84,
      child: Material(
        color: colors.surface,
        elevation: 18,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.auto_awesome_rounded, color: colors.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_style.name, style: TextStyle(color: colors.onSurface, fontWeight: FontWeight.w800, fontSize: 13))),
                  Text('${_style.id}/30', style: TextStyle(color: colors.onSurface.withValues(alpha: 0.55), fontSize: 10)),
                  IconButton(key: const ValueKey('sakinah-island-style-picker'), tooltip: 'تغيير النمط', onPressed: _openStylePicker, icon: Icon(Icons.grid_view_rounded, color: colors.primary)),
                  IconButton(tooltip: 'إغلاق الأدوات', onPressed: () => setState(() => _expanded = false), icon: const Icon(Icons.close_rounded)),
                ],
              ),
              Text(_dhikr, textAlign: TextAlign.center, style: TextStyle(color: colors.onSurface, fontSize: 15, fontWeight: FontWeight.w700, height: 1.6)),
              const SizedBox(height: 9),
              Row(
                children: [
                  IconButton(onPressed: _previousDhikr, icon: const Icon(Icons.chevron_right_rounded), tooltip: 'الذكر السابق'),
                  Expanded(child: FilledButton.icon(onPressed: widget.controller.incrementTasbih, icon: const Icon(Icons.touch_app_rounded, size: 17), label: Text('سبّحت  ${widget.controller.tasbihCount}'))),
                  IconButton(onPressed: _nextDhikr, icon: const Icon(Icons.chevron_left_rounded), tooltip: 'الذكر التالي'),
                  IconButton(onPressed: _copyDhikr, icon: const Icon(Icons.copy_rounded), tooltip: 'نسخ الذكر'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

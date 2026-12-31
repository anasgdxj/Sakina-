import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../theme/sakinah_tokens.dart';

class FloatingDhikrSettingsScreen extends StatefulWidget {
  const FloatingDhikrSettingsScreen({super.key});

  @override
  State<FloatingDhikrSettingsScreen> createState() => _FloatingDhikrSettingsScreenState();
}

class _FloatingDhikrSettingsScreenState extends State<FloatingDhikrSettingsScreen> {
  static const List<String> _styles = [
    'الشريط العلوي المنزلق','الفقاعة العائمة','الحبة الزجاجية الضبابية','البطاقة المنبثقة',
    'الذكر المتدرج التلاشي','النص المتحرك الشريطي','النافذة المصغرة الجانبية','عداد التسبيح العائم',
    'الإشعار الصوتي المرئي','الجزيرة التفاعلية','توقيع الزاوية الثابت','السحابة المنبثقة الصاعدة',
    'البطاقة المزدوجة','الومضة اللطيفة عند الفتح','الوضع الليلي الخافت','الحواف المضيئة التفاعلية',
    'الذكر الجانبي الهادئ','الشريط الصوتي','المؤشر العمودي','بطاقة الذكر السريعة',
    'خط الذكر السفلي','التذكير السياقي','الفقاعة الطرفية','الوميض الشفاف',
    'شريط التنفس','موجة الذكر','بطاقة الذكر المضيئة','الذكر المنقسم','الهالة الهادئة','المدار التفاعلي'
  ];

  bool _loading = true;
  bool _enabled = false;
  bool _busy = false;
  int _styleId = 10;
  int _durationSeconds = 12;
  int _intervalMinutes = 15;
  int _snoozeMinutes = 30;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final values = await AndroidNativeBridge.getFloatingDhikrSettings();
    if (!mounted) return;
    setState(() {
      _enabled = values['enabled'] == true;
      _styleId = (values['styleId'] as num?)?.toInt() ?? 10;
      _durationSeconds = (values['durationSeconds'] as num?)?.toInt() ?? 12;
      _intervalMinutes = (values['intervalMinutes'] as num?)?.toInt() ?? 15;
      _snoozeMinutes = (values['snoozeMinutes'] as num?)?.toInt() ?? 30;
      _loading = false;
    });
  }

  Future<void> _save({bool start = false}) async {
    setState(() => _busy = true);
    try {
      final saved = await AndroidNativeBridge.configureFloatingDhikr(
        enabled: _enabled,
        styleId: _styleId,
        durationSeconds: _durationSeconds,
        intervalMinutes: _intervalMinutes,
        snoozeMinutes: _snoozeMinutes,
      );
      if (!saved) throw Exception('تعذر حفظ إعدادات الأذكار العائمة');
      if (start && _enabled) {
        final granted = await AndroidNativeBridge.isFloatingIslandPermissionGranted();
        if (!granted) {
          await AndroidNativeBridge.requestFloatingIslandPermission();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('امنح سكينة صلاحية الظهور فوق التطبيقات، ثم ارجع واضغط «حفظ وتشغيل الجدولة».'),
          ));
          return;
        }
        final started = await AndroidNativeBridge.startFloatingIsland();
        if (!started) throw Exception('تعذر تشغيل خدمة الأذكار العائمة');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_enabled ? 'حُفظت الجدولة. سيظهر الذكر خارج سكينة فقط.' : 'تم إيقاف الأذكار العائمة.'),
      ));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = SakinahPalette.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SakinahBackdrop(
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 36),
                  children: [
                    Row(children: [
                      IconButton(onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(CupertinoIcons.chevron_back), tooltip: 'رجوع'),
                      const SizedBox(width: 8),
                      Expanded(child: Text('الأذكار العائمة', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: SakinahType.ui(size: 22, weight: FontWeight.w800, color: palette.textPrimary))),
                    ]),
                    const SizedBox(height: 8),
                    Text('تذكيرات نظامية مؤقتة تظهر فوق التطبيقات الأخرى فقط. تختفي تلقائياً وتتوقف عند العودة إلى سكينة.',
                      style: SakinahType.ui(size: 13, color: palette.textSecondary, height: 1.6)),
                    const SizedBox(height: 20),
                    _section(palette, 'التفعيل'),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: _enabled,
                      title: Text('تفعيل التذكيرات الخارجية',
                        style: SakinahType.ui(size: 14, weight: FontWeight.w700, color: palette.textPrimary)),
                      subtitle: Text('لا تظهر داخل شاشات اليوم أو المصحف أو وِردي',
                        style: SakinahType.ui(size: 11, color: palette.textSecondary)),
                      onChanged: _busy ? null : (value) async {
                        setState(() => _enabled = value);
                        await _save(start: value);
                      },
                    ),
                    const SizedBox(height: 18),
                    _section(palette, 'النمط'),
                    DropdownButtonFormField<int>(
                      value: _styleId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'نمط العرض'),
                      items: List.generate(30, (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text('${index + 1}. ${_styles[index]}', maxLines: 1, overflow: TextOverflow.ellipsis),
                      )),
                      onChanged: _busy ? null : (value) {
                        if (value == null) return;
                        setState(() => _styleId = value);
                      },
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : () async {
                        final selected = await showDialog<int>(
                          context: context,
                          builder: (dialogContext) {
                            var previewStyle = _styleId;
                            const samples = [
                              'سُبْحَانَ اللَّهِ',
                              'الْحَمْدُ لِلَّهِ',
                              'اللَّهُ أَكْبَرُ',
                              'لَا إِلَهَ إِلَّا اللَّهُ',
                              'أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ',
                              'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ',
                              'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
                              'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ',
                            ];
                            var sampleIndex = 0;
                            return StatefulBuilder(
                              builder: (context, setPreview) {
                                final backgrounds = [
                                  const Color(0xFF183238), const Color(0xFF27364B),
                                  const Color(0xFF3A2D43), const Color(0xFF293B31),
                                  const Color(0xFF493727), const Color(0xFF263B43),
                                ];
                                final accents = [
                                  const Color(0xFFD8B878), const Color(0xFF8CC6D7),
                                  const Color(0xFFC6A1DC), const Color(0xFFA9C99A),
                                  const Color(0xFFE0A878), const Color(0xFF9DB9E8),
                                ];
                                final i = previewStyle - 1;
                                final accent = accents[i % accents.length];
                                final vertical = i % 3 == 0;
                                final alignments = [
                                  Alignment.topCenter, Alignment.centerRight, Alignment.bottomCenter,
                                  Alignment.centerLeft, Alignment.topRight, Alignment.bottomLeft,
                                ];
                                return AlertDialog(
                                  title: const Text('معاينة النمط قبل التفعيل'),
                                  content: SizedBox(
                                    width: 340,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('النمط $previewStyle من 30 · ${_styles[i]}',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(fontWeight: FontWeight.w700)),
                                        const SizedBox(height: 12),
                                        Container(
                                          height: 300,
                                          width: double.infinity,
                                          clipBehavior: Clip.antiAlias,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(24),
                                            gradient: const LinearGradient(
                                              begin: Alignment.topLeft, end: Alignment.bottomRight,
                                              colors: [Color(0xFF26383A), Color(0xFF101719)],
                                            ),
                                            border: Border.all(color: Theme.of(context).dividerColor),
                                          ),
                                          child: Stack(
                                            children: [
                                              const Positioned(top: 24, left: 0, right: 0,
                                                child: Center(child: Text('معاينة شاشة الهاتف',
                                                  style: TextStyle(color: Colors.white54, fontSize: 11)))),
                                              Align(
                                                alignment: alignments[i % alignments.length],
                                                child: Padding(
                                                  padding: const EdgeInsets.all(12),
                                                  child: Container(
                                                    padding: EdgeInsets.symmetric(
                                                      horizontal: 12 + (i % 3) * 3.0,
                                                      vertical: 9 + (i % 4) * 2.0,
                                                    ),
                                                    decoration: BoxDecoration(
                                                      color: backgrounds[i % backgrounds.length],
                                                      borderRadius: BorderRadius.circular(
                                                        [8.0, 15.0, 24.0, 32.0, 48.0, 5.0][i % 6]),
                                                      border: Border.all(color: accent, width: i % 5 == 0 ? 2 : 1),
                                                      boxShadow: [BoxShadow(color: accent.withValues(alpha: .25), blurRadius: 18)],
                                                    ),
                                                    child: Flex(
                                                      direction: vertical ? Axis.vertical : Axis.horizontal,
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(CupertinoIcons.sparkles, color: accent, size: 18 + i % 4),
                                                        SizedBox(width: vertical ? 0 : 8, height: vertical ? 7 : 0),
                                                        ConstrainedBox(
                                                          constraints: const BoxConstraints(maxWidth: 235),
                                                          child: Text(samples[sampleIndex],
                                                            textAlign: TextAlign.center,
                                                            style: TextStyle(color: Colors.white,
                                                              fontSize: 12 + i % 4, height: 1.5,
                                                              fontWeight: FontWeight.w700)),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const Positioned(bottom: 12, left: 0, right: 0,
                                                child: Center(child: Text('المعاينة داخل التطبيق فقط',
                                                  style: TextStyle(color: Colors.white38, fontSize: 10)))),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          children: [
                                            IconButton(
                                              onPressed: () => setPreview(() => sampleIndex = (sampleIndex - 1 + samples.length) % samples.length),
                                              icon: const Icon(CupertinoIcons.chevron_right),
                                            ),
                                            Expanded(child: Text('تبديل الذكر', textAlign: TextAlign.center,
                                              style: Theme.of(context).textTheme.bodySmall)),
                                            IconButton(
                                              onPressed: () => setPreview(() => sampleIndex = (sampleIndex + 1) % samples.length),
                                              icon: const Icon(CupertinoIcons.chevron_left),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            IconButton(
                                              onPressed: () => setPreview(() => previewStyle = (previewStyle - 2 + 30) % 30 + 1),
                                              icon: const Icon(CupertinoIcons.chevron_right),
                                            ),
                                            Expanded(child: Text('تغيير النمط', textAlign: TextAlign.center,
                                              style: Theme.of(context).textTheme.bodySmall)),
                                            IconButton(
                                              onPressed: () => setPreview(() => previewStyle = previewStyle % 30 + 1),
                                              icon: const Icon(CupertinoIcons.chevron_left),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(dialogContext),
                                      child: const Text('إغلاق')),
                                    FilledButton(onPressed: () => Navigator.pop(dialogContext, previewStyle),
                                      child: const Text('اعتماد النمط')),
                                  ],
                                );
                              },
                            );
                          },
                        );
                        if (selected != null && mounted) setState(() => _styleId = selected);
                      },
                      icon: const Icon(CupertinoIcons.eye),
                      label: const Text('معاينة الأنماط وتبديل الذكر'),
                    ),
                    const SizedBox(height: 18),
                    _section(palette, 'الجدولة'),
                    _choice('مدة ظهور الذكر', _durationSeconds, const [5, 8, 12, 15, 20, 30, 45, 60], 'ثانية',
                      (value) => setState(() => _durationSeconds = value)),
                    _choice('الفاصل بين التذكيرات', _intervalMinutes, const [1, 5, 10, 15, 20, 30, 45, 60, 90, 120, 180], 'دقيقة',
                      (value) => setState(() => _intervalMinutes = value)),
                    _choice('مدة الغفوة عند الضغط', _snoozeMinutes, const [1, 5, 10, 15, 30, 45, 60, 90, 120, 240], 'دقيقة',
                      (value) => setState(() => _snoozeMinutes = value)),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _busy ? null : () => _save(start: _enabled),
                      icon: const Icon(CupertinoIcons.checkmark_alt),
                      label: Text(_enabled ? 'حفظ وتشغيل الجدولة' : 'حفظ الإعدادات'),
                    ),
                    if (_enabled) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : () async {
                          setState(() => _enabled = false);
                          await _save();
                        },
                        icon: const Icon(CupertinoIcons.stop_circle),
                        label: const Text('إيقاف الأذكار العائمة'),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text('يتطلب أندرويد السماح بالظهور فوق التطبيقات. الضغط على التذكير يفعّل الغفوة للمدة المحددة، وإشعار الخدمة يتيح الإيقاف الفوري.',
                      style: SakinahType.ui(size: 11, color: palette.textSecondary, height: 1.5)),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _section(SakinahPalette palette, String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: SakinahType.ui(size: 13, weight: FontWeight.w800, color: palette.accent)),
  );

  Widget _choice(String label, int value, List<int> values, String suffix, ValueChanged<int> onChanged) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(children: [
      Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
      const SizedBox(width: 10),
      DropdownButton<int>(
        value: value,
        items: values.map((item) => DropdownMenuItem(value: item, child: Text('$item $suffix'))).toList(),
        onChanged: _busy ? null : (next) { if (next != null) onChanged(next); },
      ),
    ]),
  );
}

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

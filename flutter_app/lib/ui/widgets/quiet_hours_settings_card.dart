import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';

class QuietHoursSettingsCard extends StatefulWidget {
  const QuietHoursSettingsCard({
    super.key,
    required this.palette,
    required this.isArabic,
  });

  final SakeenahSanctuaryPalette palette;
  final bool isArabic;

  @override
  State<QuietHoursSettingsCard> createState() => _QuietHoursSettingsCardState();
}

class _QuietHoursSettingsCardState extends State<QuietHoursSettingsCard> {
  bool _enabled = false;
  bool _allowPrayerReminders = true;
  int _startMinute = 22 * 60;
  int _endMinute = 7 * 60;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  bool get _isArabic => widget.isArabic;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await AndroidNativeBridge.getQuietHoursSettings();
      if (!mounted) return;
      setState(() {
        _enabled = settings['enabled'] == true;
        _startMinute = ((settings['startMinute'] as num?)?.toInt() ?? 22 * 60).clamp(0, 1439).toInt();
        _endMinute = ((settings['endMinute'] as num?)?.toInt() ?? 7 * 60).clamp(0, 1439).toInt();
        _allowPrayerReminders = settings['allowPrayerReminders'] != false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _isArabic
            ? 'تعذّر تحميل إعدادات الساعات الهادئة.'
            : 'Could not load quiet-hours settings.';
      });
    }
  }

  Future<void> _save({
    bool? enabled,
    int? startMinute,
    int? endMinute,
    bool? allowPrayerReminders,
  }) async {
    if (_saving) return;
    final nextEnabled = enabled ?? _enabled;
    final nextStart = startMinute ?? _startMinute;
    final nextEnd = endMinute ?? _endMinute;
    final nextExemption = allowPrayerReminders ?? _allowPrayerReminders;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await AndroidNativeBridge.saveQuietHoursSettings(
        enabled: nextEnabled,
        startMinute: nextStart,
        endMinute: nextEnd,
        allowPrayerReminders: nextExemption,
      );
      if (!mounted) return;
      setState(() {
        _enabled = saved['enabled'] == true;
        _startMinute = ((saved['startMinute'] as num?)?.toInt() ?? nextStart).clamp(0, 1439).toInt();
        _endMinute = ((saved['endMinute'] as num?)?.toInt() ?? nextEnd).clamp(0, 1439).toInt();
        _allowPrayerReminders = saved['allowPrayerReminders'] == true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = _isArabic
            ? 'لم يتم حفظ إعدادات الساعات الهادئة.'
            : 'Quiet-hours settings could not be saved.';
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _chooseTime({required bool start}) async {
    if (_saving) return;
    final current = start ? _startMinute : _endMinute;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
      helpText: start
          ? (_isArabic ? 'بداية الساعات الهادئة' : 'Quiet hours start')
          : (_isArabic ? 'نهاية الساعات الهادئة' : 'Quiet hours end'),
    );
    if (picked == null || !mounted) return;
    final minutes = picked.hour * 60 + picked.minute;
    await _save(startMinute: start ? minutes : null, endMinute: start ? null : minutes);
  }

  String _formatMinute(int minutes) {
    final time = TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
    return time.format(context);
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.nights_stay_outlined, color: palette.terracotta),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _isArabic ? 'الساعات الهادئة' : 'Quiet hours',
                  style: TextStyle(color: palette.ink, fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ),
              if (_saving)
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: palette.terracotta),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            _isArabic
                ? 'إسكات التنبيهات الاختيارية ضمن فترة تحددها. لا تتوقف جدولة مواقيت الصلاة.'
                : 'Silence optional alerts during your chosen interval. Prayer-time scheduling remains active.',
            style: TextStyle(color: palette.inkMuted, fontSize: 11.5, height: 1.45),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: LinearProgressIndicator(),
            )
          else ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                _isArabic ? 'تفعيل الساعات الهادئة' : 'Enable quiet hours',
                style: TextStyle(color: palette.ink, fontWeight: FontWeight.w700),
              ),
              value: _enabled,
              activeColor: palette.terracotta,
              onChanged: _saving ? null : (value) => _save(enabled: value),
            ),
            if (_enabled) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : () => _chooseTime(start: true),
                      icon: const Icon(Icons.bedtime_outlined, size: 17),
                      label: Text(
                        '${_isArabic ? 'من' : 'From'} ${_formatMinute(_startMinute)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : () => _chooseTime(start: false),
                      icon: const Icon(Icons.wb_sunny_outlined, size: 17),
                      label: Text(
                        '${_isArabic ? 'إلى' : 'Until'} ${_formatMinute(_endMinute)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _isArabic ? 'السماح بتنبيهات الصلاة' : 'Allow prayer reminders',
                  style: TextStyle(color: palette.ink, fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  _isArabic
                      ? 'هذا الاستثناء يخص الصلوات فقط، ولا يفتح التنبيهات الأخرى.'
                      : 'This exemption applies to prayers only, never to other notifications.',
                  style: TextStyle(color: palette.inkMuted, fontSize: 11),
                ),
                value: _allowPrayerReminders,
                activeColor: palette.terracotta,
                onChanged: _saving ? null : (value) => _save(allowPrayerReminders: value),
              ),
              if (_startMinute == _endMinute)
                Text(
                  _isArabic
                      ? 'تساوي وقت البداية والنهاية يعني الصمت طوال اليوم.'
                      : 'Matching start and end times mean quiet hours all day.',
                  style: TextStyle(color: palette.inkMuted, fontSize: 11),
                ),
            ],
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(_error!, style: TextStyle(color: palette.terracotta, fontSize: 11.5)),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _saving ? null : _load,
                child: Text(_isArabic ? 'إعادة المحاولة' : 'Retry'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

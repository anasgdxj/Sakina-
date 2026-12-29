import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../countdown/data/transition_preferences.dart';
import '../../design/sakeenah_v4_tokens.dart';

class SakeenahAccountScreen extends StatefulWidget {
  final Locale locale;
  final SakeenahThemeMode themeMode;
  final SakeenahMaterialStyle materialStyle;
  final ValueChanged<SakeenahMaterialStyle>? onMaterialStyleChanged;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<SakeenahThemeMode> onThemeModeChanged;

  const SakeenahAccountScreen({
    super.key,
    required this.locale,
    required this.themeMode,
    this.materialStyle = SakeenahMaterialStyle.glass,
    this.onMaterialStyleChanged,
    required this.onLocaleChanged,
    required this.onThemeModeChanged,
  });

  @override
  State<SakeenahAccountScreen> createState() => _SakeenahAccountScreenState();
}

class _SakeenahAccountScreenState extends State<SakeenahAccountScreen> {
  Map<String, dynamic> _account = const <String, dynamic>{'signedIn': false};
  bool _loading = true;
  bool _busy = false;
  bool _quietHoursLoading = true;
  bool _transitionSoundEnabled = TransitionPreferences.defaultSoundEnabled;
  String? _transitionSoundError;
  bool _quietHoursBusy = false;
  bool _quietHoursEnabled = false;
  bool _allowPrayerRemindersDuringQuietHours = true;
  int _quietHoursStartMinute = 22 * 60;
  int _quietHoursEndMinute = 7 * 60;
  String? _quietHoursError;
  String? _error;
  late Locale _locale;
  late SakeenahThemeMode _themeMode;

  bool get _isArabic => _locale.languageCode == 'ar';
  SakeenahV4Palette get _palette => SakeenahV4Palette.fromChrono(
        mode: _themeMode,
        now: DateTime.now(),
      );

  @override
  void initState() {
    super.initState();
    _locale = widget.locale;
    _themeMode = widget.themeMode;
    _refreshAccount();
    _loadQuietHours();
    _loadTransitionSound();
  }

  @override
  void didUpdateWidget(covariant SakeenahAccountScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.locale != widget.locale) _locale = widget.locale;
    if (oldWidget.themeMode != widget.themeMode) _themeMode = widget.themeMode;
  }

  Future<void> _refreshAccount() async {
    try {
      final status = await AndroidNativeBridge.getGoogleAccountStatus();
      if (!mounted) return;
      setState(() {
        _account = status;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _isArabic
            ? 'تعذّر قراءة حالة الحساب. يمكنك متابعة استخدام سكينة محلياً.'
            : 'Could not read account status. You can continue using Sakeenah locally.';
      });
    }
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await AndroidNativeBridge.signInWithGoogle();
      if (!mounted) return;
      if (result['status'] == 'cancelled') {
        setState(() => _busy = false);
        return;
      }
      await _refreshAccount();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _isArabic
            ? 'لم يكتمل تسجيل الدخول. تحقق من إعداد Google ثم حاول مجدداً.'
            : 'Sign-in did not complete. Check Google configuration and try again.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_isArabic ? 'تسجيل الخروج؟' : 'Sign out?'),
        content: Text(_isArabic
            ? 'سيبقى استخدام سكينة وبياناتك المحلية متاحين على هذا الجهاز.'
            : 'Sakeenah and your local data remain available on this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(_isArabic ? 'تسجيل الخروج' : 'Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AndroidNativeBridge.signOutGoogle();
      await _refreshAccount();
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = _isArabic
              ? 'تعذّر تسجيل الخروج الآن.'
              : 'Unable to sign out right now.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }



  int _readMinute(Object? value, int fallback) {
    final parsed = value is num ? value.toInt() : int.tryParse('$value');
    if (parsed == null || parsed < 0 || parsed > 1439) return fallback;
    return parsed;
  }

  Future<void> _loadTransitionSound() async {
    final enabled = await TransitionPreferences.loadSoundEnabled();
    if (!mounted) return;
    setState(() {
      _transitionSoundEnabled = enabled;
      _transitionSoundError = null;
    });
  }

  Future<void> _saveTransitionSound(bool enabled) async {
    final previousValue = _transitionSoundEnabled;
    setState(() {
      _transitionSoundEnabled = enabled;
      _transitionSoundError = null;
    });
    try {
      await TransitionPreferences.saveSoundEnabled(enabled);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _transitionSoundEnabled = previousValue;
        _transitionSoundError = _isArabic
            ? 'تعذّر حفظ إعداد الصوت. بقي الخيار السابق كما هو.'
            : 'Could not save the sound setting. The previous value was restored.';
      });
    }
  }

  Future<void> _loadQuietHours() async {
    try {
      final settings = await AndroidNativeBridge.getQuietHoursSettings();
      if (!mounted) return;
      setState(() {
        _quietHoursEnabled = settings['enabled'] == true;
        _quietHoursStartMinute = _readMinute(settings['startMinute'], 22 * 60);
        _quietHoursEndMinute = _readMinute(settings['endMinute'], 7 * 60);
        _allowPrayerRemindersDuringQuietHours =
            settings['allowPrayerReminders'] != false;
        _quietHoursLoading = false;
        _quietHoursError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _quietHoursLoading = false;
        _quietHoursError = _isArabic
            ? 'تعذّر قراءة إعدادات ساعات الهدوء.'
            : 'Could not load quiet-hours settings.';
      });
    }
  }

  Future<void> _saveQuietHours({
    bool? enabled,
    int? startMinute,
    int? endMinute,
    bool? allowPrayerReminders,
  }) async {
    if (_quietHoursBusy) return;
    final nextEnabled = enabled ?? _quietHoursEnabled;
    final nextStart = startMinute ?? _quietHoursStartMinute;
    final nextEnd = endMinute ?? _quietHoursEndMinute;
    final nextAllowPrayer = allowPrayerReminders ??
        _allowPrayerRemindersDuringQuietHours;
    if (nextStart < 0 || nextStart > 1439 || nextEnd < 0 || nextEnd > 1439) {
      return;
    }
    setState(() {
      _quietHoursBusy = true;
      _quietHoursError = null;
    });
    try {
      final saved = await AndroidNativeBridge.saveQuietHoursSettings(
        enabled: nextEnabled,
        startMinute: nextStart,
        endMinute: nextEnd,
        allowPrayerReminders: nextAllowPrayer,
      );
      if (!mounted) return;
      setState(() {
        _quietHoursEnabled = saved['enabled'] == true;
        _quietHoursStartMinute =
            _readMinute(saved['startMinute'], nextStart);
        _quietHoursEndMinute = _readMinute(saved['endMinute'], nextEnd);
        _allowPrayerRemindersDuringQuietHours =
            saved['allowPrayerReminders'] != false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _quietHoursError = _isArabic
            ? 'تعذّر حفظ ساعات الهدوء. بقيت الإعدادات السابقة كما هي.'
            : 'Quiet-hours settings could not be saved. Previous settings remain unchanged.';
      });
    } finally {
      if (mounted) setState(() => _quietHoursBusy = false);
    }
  }

  Future<void> _pickQuietHoursTime({required bool start}) async {
    final minute = start ? _quietHoursStartMinute : _quietHoursEndMinute;
    final selected = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      helpText: start
          ? (_isArabic ? 'بداية ساعات الهدوء' : 'Quiet hours start')
          : (_isArabic ? 'نهاية ساعات الهدوء' : 'Quiet hours end'),
    );
    if (selected == null || !mounted) return;
    final selectedMinute = selected.hour * 60 + selected.minute;
    await _saveQuietHours(
      startMinute: start ? selectedMinute : null,
      endMinute: start ? null : selectedMinute,
    );
  }

  String _formatQuietHoursTime(int minute) {
    return TimeOfDay(
      hour: minute ~/ 60,
      minute: minute % 60,
    ).format(context);
  }

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    final signedIn = _account['signedIn'] == true;
    final displayName = (_account['displayName'] ?? '').toString().trim();
    final photoUrl = (_account['photoUrl'] ?? '').toString();
    final locales = <(Locale, String)>[
      (const Locale('ar'), 'العربية'),
      (const Locale('en'), 'English'),
      (const Locale('tr'), 'Türkçe'),
    ];

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        backgroundColor: palette.canvas,
        foregroundColor: palette.ink,
        elevation: 0,
        title: Text(_isArabic ? 'الإعدادات' : 'Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 12, 22, 32),
          children: [
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 18, 18),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                  colors: [
                    palette.surfaceRaised,
                    Color.lerp(palette.surfaceRaised, palette.copperSoft, 0.22)!,
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: palette.line.withValues(alpha: 0.9)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: palette.copper.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(Icons.tune_rounded, color: palette.copper, size: 23),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isArabic ? 'مساحتك في سكينة' : 'Your Sakeenah space',
                          style: SakeenahV4Type.section(palette).copyWith(fontSize: 19),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isArabic
                              ? 'إدارة الحساب واللغة والتنبيهات بهدوء ووضوح.'
                              : 'Manage your account, language and notifications in one place.',
                          style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              _isArabic ? 'المظهر' : 'Appearance',
              style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.surfaceRaised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isArabic ? 'نمط الألوان' : 'Color mode',
                    style: SakeenahV4Type.body(palette).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        avatar: const Icon(Icons.auto_awesome_rounded, size: 16),
                        label: Text(_isArabic ? 'تلقائي' : 'Automatic'),
                        selected: _themeMode == SakeenahThemeMode.system,
                        onSelected: (_) {
                          setState(() => _themeMode = SakeenahThemeMode.system);
                          widget.onThemeModeChanged(SakeenahThemeMode.system);
                        },
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.light_mode_outlined, size: 16),
                        label: Text(_isArabic ? 'نهاري' : 'Day'),
                        selected: _themeMode == SakeenahThemeMode.clayLight,
                        onSelected: (_) {
                          setState(() => _themeMode = SakeenahThemeMode.clayLight);
                          widget.onThemeModeChanged(SakeenahThemeMode.clayLight);
                        },
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.dark_mode_outlined, size: 16),
                        label: Text(_isArabic ? 'ليلي' : 'Night'),
                        selected: _themeMode == SakeenahThemeMode.obsidianNight,
                        onSelected: (_) {
                          setState(() => _themeMode = SakeenahThemeMode.obsidianNight);
                          widget.onThemeModeChanged(SakeenahThemeMode.obsidianNight);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isArabic ? 'خامة الواجهة' : 'Surface style',
                    style: SakeenahV4Type.body(palette).copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        avatar: const Icon(Icons.blur_on_rounded, size: 16),
                        label: Text(_isArabic ? 'زجاجي' : 'Glass'),
                        selected: widget.materialStyle == SakeenahMaterialStyle.glass,
                        onSelected: widget.onMaterialStyleChanged == null
                            ? null
                            : (_) => widget.onMaterialStyleChanged!(SakeenahMaterialStyle.glass),
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.crop_square_rounded, size: 16),
                        label: Text(_isArabic ? 'مسطح' : 'Flat'),
                        selected: widget.materialStyle == SakeenahMaterialStyle.flat,
                        onSelected: widget.onMaterialStyleChanged == null
                            ? null
                            : (_) => widget.onMaterialStyleChanged!(SakeenahMaterialStyle.flat),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isArabic
                        ? 'يتبدل النمط التلقائي مع وقت اليوم، ويمكنك اختيار النهاري أو الليلي يدويًا.'
                        : 'Automatic mode adapts to the time of day. You can also choose day or night manually.',
                    style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted, height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Text(
              _isArabic ? 'الحساب' : 'Account',
              style: SakeenahV4Type.section(palette).copyWith(fontSize: 18),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: palette.surfaceRaised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.line),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 25,
                    backgroundColor: palette.surface,
                    backgroundImage: photoUrl.startsWith('https://')
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl.startsWith('https://')
                        ? null
                        : Icon(Icons.person_outline_rounded, color: palette.mineral),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _loading
                              ? (_isArabic ? 'جارٍ التحقق…' : 'Checking…')
                              : signedIn
                                  ? (displayName.isEmpty ? 'Google' : displayName)
                                  : (_isArabic ? 'استخدام محلي كضيف' : 'Local guest'),
                          style: SakeenahV4Type.section(palette),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          signedIn
                              ? (_isArabic ? 'حساب Google متصل' : 'Google account connected')
                              : (_isArabic ? 'لا يلزم حساب للقراءة والعبادة' : 'No account is needed to read or worship'),
                          style: SakeenahV4Type.meta(palette).copyWith(color: palette.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  if (_busy || _loading)
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: palette.copper),
                    ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: SakeenahV4Type.meta(palette).copyWith(color: palette.negative)),
            ],
            const SizedBox(height: 14),
            if (signedIn)
              OutlinedButton.icon(
                onPressed: _busy ? null : _signOut,
                icon: const Icon(Icons.logout_rounded),
                label: Text(_isArabic ? 'تسجيل الخروج من Google' : 'Sign out of Google'),
              )
            else
              FilledButton.icon(
                onPressed: _busy || _loading ? null : _signIn,
                icon: const Icon(Icons.account_circle_outlined),
                label: Text(_isArabic ? 'المتابعة باستخدام Google' : 'Continue with Google'),
                style: FilledButton.styleFrom(
                  backgroundColor: palette.mineral,
                  foregroundColor: palette.canvas,
                ),
              ),
            const SizedBox(height: 12),
            Text(
              _isArabic
                  ? 'تسجيل الدخول لا يفعّل المزامنة السحابية. تبقى بيانات العبادة على هذا الجهاز ولا تُرفع تلقائياً.'
                  : 'Signing in does not enable cloud sync. Worship data stays on this device and is not uploaded automatically.',
              style: SakeenahV4Type.meta(palette).copyWith(height: 1.65, color: palette.inkMuted),
            ),
            const SizedBox(height: 28),
            Text(
              _isArabic ? 'اللغة' : 'Language',
              style: SakeenahV4Type.section(palette),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 6),
              decoration: BoxDecoration(
                color: palette.surfaceRaised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.line),
              ),
              child: Material(
                color: Colors.transparent,
                child: Column(
                  children: [
                  for (var index = 0; index < locales.length; index++) ...[
                    RadioListTile<String>(
                      value: locales[index].$1.languageCode,
                      groupValue: _locale.languageCode,
                      activeColor: palette.copper,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        locales[index].$2,
                        style: SakeenahV4Type.body(palette),
                      ),
                      onChanged: (_) {
                        setState(() => _locale = locales[index].$1);
                        widget.onLocaleChanged(locales[index].$1);
                      },
                    ),
                    if (index != locales.length - 1)
                      Divider(height: 1, color: palette.line),
                  ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              _isArabic ? 'التنبيهات والصوت' : 'Notifications & sound',
              style: SakeenahV4Type.section(palette),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.surfaceRaised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.line),
              ),
              child: Row(
                children: [
                  Icon(Icons.notifications_active_outlined, color: palette.mineral),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isArabic ? 'الصوت الهادئ للانتقال' : 'Transition sound',
                          style: SakeenahV4Type.body(palette).copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _isArabic
                              ? 'نغمة قصيرة عند انفتاح الفانوس، ويمكنك إيقافها.'
                              : 'A short soft tone as the lantern opens. You can turn it off.',
                          style: SakeenahV4Type.meta(palette).copyWith(
                            color: palette.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    key: const Key('transition-sound-toggle'),
                    value: _transitionSoundEnabled,
                    activeThumbColor: palette.copper,
                    onChanged: _saveTransitionSound,
                  ),
                ],
              ),
            ),
            if (_transitionSoundError != null) ...[
              const SizedBox(height: 6),
              Text(
                _transitionSoundError!,
                style: SakeenahV4Type.meta(palette).copyWith(
                  color: palette.negative,
                ),
              ),
            ],

            const SizedBox(height: 28),
            Text(
              _isArabic ? 'ساعات الهدوء' : 'Quiet hours',
              style: SakeenahV4Type.section(palette),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.surfaceRaised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.line),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.bedtime_outlined, color: palette.mineral),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _isArabic ? 'تفعيل ساعات الهدوء' : 'Enable quiet hours',
                              style: SakeenahV4Type.body(palette).copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _isArabic
                                  ? 'تحديد فترة تهدأ فيها الإشعارات.'
                                  : 'Choose a period when notifications are quiet.',
                              style: SakeenahV4Type.meta(palette),
                            ),
                          ],
                        ),
                      ),
                      if (_quietHoursLoading || _quietHoursBusy)
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: palette.copper,
                          ),
                        )
                      else
                        Switch.adaptive(
                          key: const Key('quiet-hours-toggle'),
                          value: _quietHoursEnabled,
                          activeThumbColor: palette.copper,
                          onChanged: (value) => _saveQuietHours(enabled: value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: palette.line, height: 1),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('quiet-hours-start'),
                          onPressed: _quietHoursBusy || _quietHoursLoading
                              ? null
                              : () => _pickQuietHoursTime(start: true),
                          child: Column(
                            children: [
                              Text(_isArabic ? 'من' : 'From',
                                  style: SakeenahV4Type.meta(palette)),
                              const SizedBox(height: 3),
                              Text(
                                _formatQuietHoursTime(_quietHoursStartMinute),
                                style: SakeenahV4Type.section(palette),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('quiet-hours-end'),
                          onPressed: _quietHoursBusy || _quietHoursLoading
                              ? null
                              : () => _pickQuietHoursTime(start: false),
                          child: Column(
                            children: [
                              Text(_isArabic ? 'إلى' : 'Until',
                                  style: SakeenahV4Type.meta(palette)),
                              const SizedBox(height: 3),
                              Text(
                                _formatQuietHoursTime(_quietHoursEndMinute),
                                style: SakeenahV4Type.section(palette),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: palette.line, height: 1),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isArabic
                              ? 'السماح بتنبيهات الصلاة أثناء ساعات الهدوء'
                              : 'Allow prayer reminders during quiet hours',
                          style: SakeenahV4Type.body(palette),
                        ),
                      ),
                      Switch.adaptive(
                        key: const Key('quiet-hours-prayer-exemption-toggle'),
                        value: _allowPrayerRemindersDuringQuietHours,
                        activeThumbColor: palette.copper,
                        onChanged: _quietHoursBusy || _quietHoursLoading
                            ? null
                            : (value) => _saveQuietHours(
                                  allowPrayerReminders: value,
                                ),
                      ),
                    ],
                  ),
                  if (_quietHoursError != null) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        _quietHoursError!,
                        style: SakeenahV4Type.meta(palette).copyWith(
                          color: palette.negative,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      _isArabic
                          ? 'إذا تساوى وقت البداية والنهاية، تمتد ساعات الهدوء طوال اليوم.'
                          : 'When start and end times match, quiet hours cover the entire day.',
                      style: SakeenahV4Type.meta(palette).copyWith(
                        color: palette.inkMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

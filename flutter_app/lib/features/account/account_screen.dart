import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../design/sakeenah_v4_tokens.dart';
import '../../data/sakeenah_backup_repository.dart';

class SakeenahAccountScreen extends StatefulWidget {
  final Locale locale;
  final SakeenahThemeMode themeMode;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<SakeenahThemeMode> onThemeModeChanged;

  const SakeenahAccountScreen({
    super.key,
    required this.locale,
    required this.themeMode,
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
  bool _backupBusy = false;
  bool _quietHoursLoading = true;
  bool _quietHoursBusy = false;
  bool _quietHoursEnabled = false;
  bool _allowPrayerRemindersDuringQuietHours = true;
  int _quietHoursStartMinute = 22 * 60;
  int _quietHoursEndMinute = 7 * 60;
  String? _quietHoursError;
  final SakeenahBackupRepository _backupRepository = SakeenahBackupRepository();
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

  void _showBackupMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final palette = _palette;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: palette.surfaceRaised,
          content: Text(
            message,
            style: TextStyle(
              color: isError ? palette.negative : palette.ink,
              fontFamily: SakeenahV4Type.arabic,
            ),
          ),
        ),
      );
  }

  Future<void> _exportBackup() async {
    if (_backupBusy) return;
    setState(() => _backupBusy = true);
    try {
      final json = await _backupRepository.exportBackupJson();
      final saved = await AndroidNativeBridge.exportBackupJson(json);
      if (!mounted) return;
      _showBackupMessage(
        saved
            ? (_isArabic
                ? 'حُفظ ملف النسخة الاحتياطية في المكان الذي اخترته.'
                : 'The backup file was saved to your chosen location.')
            : (_isArabic
                ? 'أُلغيت عملية الحفظ.'
                : 'Backup export was cancelled.'),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      _showBackupMessage(error.message.toString(), isError: true);
    } catch (_) {
      if (!mounted) return;
      _showBackupMessage(
        _isArabic
            ? 'تعذّر إنشاء النسخة الاحتياطية أو حفظها. لم تُحذف بياناتك.'
            : 'Could not create or save the backup. Your data was not deleted.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _restoreBackup() async {
    if (_backupBusy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_isArabic ? 'استعادة نسخة احتياطية' : 'Restore a backup'),
        content: Text(
          _isArabic
              ? 'ستُدمج البيانات المدعومة مع بيانات هذا الجهاز. لن تُحذف العلامات أو اليوميات الحالية.'
              : 'Supported data will be merged with this device. Existing bookmarks and journal entries will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_isArabic ? 'اختيار ملف' : 'Choose file'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() => _backupBusy = true);
    try {
      final rawJson = await AndroidNativeBridge.importBackupJson();
      if (!mounted) return;
      if (rawJson == null) {
        _showBackupMessage(
          _isArabic ? 'أُلغيت عملية الاستعادة.' : 'Backup restore was cancelled.',
        );
        return;
      }
      final summary = await _backupRepository.restoreBackupJson(rawJson);
      if (!mounted) return;
      if (summary.restoredLocale != null) {
        final locale = Locale(summary.restoredLocale!);
        setState(() => _locale = locale);
        widget.onLocaleChanged(locale);
      }
      if (summary.restoredThemeMode != null) {
        final mode = SakeenahThemeMode.fromId(summary.restoredThemeMode);
        setState(() => _themeMode = mode);
        widget.onThemeModeChanged(mode);
      }
      _showBackupMessage(
        _isArabic
            ? 'اكتمل الدمج: ${summary.addedBookmarks} علامة مصحف، ${summary.addedLocalBookmarks} علامة محلية، ${summary.addedCompletedJuz} جزء، ${summary.addedJournalEntries} تدوينة، ${summary.addedKhatmahPlans} خطة ختمة، ${summary.mergedHabitDays} يوم عادات، ${summary.addedCustomDhikrs} ذكر مخصص، ${summary.addedHifzEntries} سجل حفظ، و${summary.addedResearchNotes} ملاحظة. ${summary.restoredPrayerSettings ? 'استُعيدت المدينة وإعدادات الصلاة، وبقيت التنبيهات متوقفة حتى تفعيلها يدوياً.' : summary.keptExistingPrayerSettings ? 'احتُفظ بالمدينة الموجودة.' : 'لا تتضمن النسخة مدينة مختارة.'} ${summary.restoredActiveKhatmahPlan ? 'استُعيدت خطة الختمة الحالية.' : ''} ${summary.restoredQuietHours ? 'استُعيدت ساعات الهدوء.' : ''} ${summary.restoredLocale != null || summary.restoredThemeMode != null ? 'استُعيدت اللغة والمظهر.' : ''} ${summary.restoredCuratedDhikrCounters} عداد ذكر، و${summary.mergedPilgrimageSteps} خطوة من دليل الحج والعمرة.'
            : 'Restore merged ${summary.addedBookmarks} Quran bookmarks, ${summary.addedLocalBookmarks} local bookmarks, ${summary.addedCompletedJuz} juz, ${summary.addedJournalEntries} journal entries, ${summary.addedKhatmahPlans} Khatmah plans, ${summary.mergedHabitDays} habit days, ${summary.addedCustomDhikrs} custom adhkar, ${summary.addedHifzEntries} Hifz records and ${summary.addedResearchNotes} research notes. ${summary.restoredPrayerSettings ? 'City and prayer settings restored; reminders remain off until you enable them.' : summary.keptExistingPrayerSettings ? 'Existing city kept.' : 'No selected city was in the backup.'} ${summary.restoredActiveKhatmahPlan ? 'Active Khatmah plan restored.' : ''} ${summary.restoredQuietHours ? 'Quiet hours restored.' : ''} ${summary.restoredLocale != null || summary.restoredThemeMode != null ? 'Language and appearance restored.' : ''} ${summary.restoredCuratedDhikrCounters} dhikr counters and ${summary.mergedPilgrimageSteps} pilgrimage checklist steps merged.',
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      _showBackupMessage(error.message.toString(), isError: true);
    } catch (_) {
      if (!mounted) return;
      _showBackupMessage(
        _isArabic
            ? 'تعذّرت استعادة الملف. تحقق من أنه نسخة JSON صالحة من نور الأبد أو سكينة.'
            : 'The file could not be restored. Choose a valid Noor Al-Abad or Sakeenah JSON backup.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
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
    final themes = <(SakeenahThemeMode, String, String)>[
      (SakeenahThemeMode.system, 'تلقائي', 'Automatic'),
      (SakeenahThemeMode.clayLight, 'فاتح', 'Daylight'),
      (SakeenahThemeMode.obsidianNight, 'داكن', 'Sanctuary Night'),
    ];

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        backgroundColor: palette.canvas,
        foregroundColor: palette.ink,
        elevation: 0,
        title: Text(_isArabic ? 'الحساب ومساحتك' : 'Account & space'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.fromSTEB(22, 12, 22, 32),
          children: [
            Text(
              _isArabic ? 'حسابك' : 'Your account',
              style: SakeenahV4Type.display(palette),
            ),
            const SizedBox(height: 8),
            Text(
              _isArabic
                  ? 'استخدم سكينة كضيف، أو اربط حساب Google لتسجيل الدخول.'
                  : 'Use Sakeenah as a guest, or connect Google to sign in.',
              style: SakeenahV4Type.body(palette).copyWith(color: palette.inkMuted),
            ),
            const SizedBox(height: 22),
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
                  ? 'تسجيل الدخول لا يعني أن المزامنة السحابية مفعّلة. تبقى بيانات العبادة على هذا الجهاز، واستخدم النسخ الاحتياطي لنقلها بأمان.'
                  : 'Signing in does not mean cloud sync is enabled. Worship data stays on this device; use backup to move it safely.',
              style: SakeenahV4Type.meta(palette).copyWith(height: 1.65, color: palette.inkMuted),
            ),
            const SizedBox(height: 30),
            Text(_isArabic ? 'اللغة' : 'Language', style: SakeenahV4Type.section(palette)),
            const SizedBox(height: 8),
            ...locales.map((entry) => RadioListTile<String>(
                  value: entry.$1.languageCode,
                  groupValue: _locale.languageCode,
                  activeColor: palette.copper,
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.$2),
                  onChanged: (_) {
                    setState(() => _locale = entry.$1);
                    widget.onLocaleChanged(entry.$1);
                  },
                )),
            const SizedBox(height: 18),
            Text(_isArabic ? 'المظهر' : 'Appearance', style: SakeenahV4Type.section(palette)),
            const SizedBox(height: 8),
            ...themes.map((entry) => RadioListTile<SakeenahThemeMode>(
                  value: entry.$1,
                  groupValue: _themeMode,
                  activeColor: palette.copper,
                  contentPadding: EdgeInsets.zero,
                  title: Text(_isArabic ? entry.$2 : entry.$3),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _themeMode = value);
                    widget.onThemeModeChanged(value);
                  },
                )),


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
            const SizedBox(height: 28),
            Text(
              _isArabic ? 'بياناتك والنسخ الاحتياطي' : 'Your data and backups',
              style: SakeenahV4Type.section(palette),
            ),
            const SizedBox(height: 8),
            Text(
              _isArabic
                  ? 'أنشئ ملف JSON يتضمن موضع القراءة والعلامات والختمة والورد واليوميات والأذكار المخصصة وسجل الحفظ والمراجعة وخطوات الحج والعمرة والخطط والعادات والملاحظات، إضافة إلى المدينة المختارة وساعات الهدوء. تدمج الاستعادة السجلات وتحافظ على التقدم الأحدث.'
                  : 'Create a JSON file with reading position, bookmarks, Khatmah plans, Hajj and Umrah checklist progress, habits, custom adhkar, Hifz review progress, research notes, daily wird, journal entries, selected city and quiet hours. Restore merges records and keeps the most advanced progress.',
              style: SakeenahV4Type.body(palette).copyWith(
                color: palette.inkMuted,
                height: 1.65,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: palette.surfaceRaised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: palette.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: _backupBusy ? null : _exportBackup,
                    icon: _backupBusy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_alt_rounded),
                    label: Text(_isArabic ? 'إنشاء نسخة احتياطية' : 'Create backup'),
                  ),
                  const SizedBox(height: 9),
                  OutlinedButton.icon(
                    onPressed: _backupBusy ? null : _restoreBackup,
                    icon: const Icon(Icons.restore_rounded),
                    label: Text(_isArabic ? 'استعادة من ملف' : 'Restore from file'),
                  ),
                  if (_backupBusy) ...[
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      minHeight: 2,
                      color: palette.copper,
                      backgroundColor: palette.line,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isArabic
                  ? 'النسخة يدوية ومحلية وليست مزامنة سحابية. تشمل بيانات Room الشخصية المدعومة حالياً، والاستعادة لا تحذف السجلات الموجودة بل تدمجها وتحافظ على التقدم الأعلى. لا تستبدل المدينة المختارة ولا تعيد تفعيل تنبيهات الصلاة تلقائياً. ملف JSON غير مشفّر؛ احفظه في مكان خاص ولا تشاركه عبر روابط عامة.'
                  : 'Backups are manual and local, not cloud sync. Supported Room-backed personal records are included. Restore never clears existing rows; it merges records and preserves stronger progress. It keeps an already selected city and does not enable prayer reminders automatically. The JSON file is not encrypted; keep it private and do not share it through public links.',
              style: SakeenahV4Type.meta(palette).copyWith(
                color: palette.inkMuted,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

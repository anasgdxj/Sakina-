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
  final SakeenahBackupRepository _backupRepository = SakeenahBackupRepository();
  String? _error;

  bool get _isArabic => widget.locale.languageCode == 'ar';
  SakeenahV4Palette get _palette =>
      SakeenahV4Palette.fromBrightness(Theme.of(context).brightness);

  @override
  void initState() {
    super.initState();
    _refreshAccount();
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
      _showBackupMessage(
        _isArabic
            ? 'اكتمل الدمج: ${summary.addedBookmarks} علامة، ${summary.addedCompletedJuz} جزء، ${summary.addedJournalEntries} تدوينة، ${summary.mergedFavoriteNames} اسماً مفضلاً، و${summary.mergedDhikrCounters} عدّاد ذكر. ${summary.restoredKhatmahPlan ? 'استُعيدت خطة الختمة.' : 'حُفظت خطة الختمة الموجودة.'}'
            : 'Restore merged ${summary.addedBookmarks} bookmarks, ${summary.addedCompletedJuz} juz, ${summary.addedJournalEntries} journal entries, ${summary.mergedFavoriteNames} favorite names and ${summary.mergedDhikrCounters} dhikr counters; Khatmah plan ${summary.restoredKhatmahPlan ? 'restored' : 'kept'}.',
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
                style: FilledButton.styleFrom(backgroundColor: palette.mineral),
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
                  groupValue: widget.locale.languageCode,
                  activeColor: palette.copper,
                  contentPadding: EdgeInsets.zero,
                  title: Text(entry.$2),
                  onChanged: (_) => widget.onLocaleChanged(entry.$1),
                )),
            const SizedBox(height: 18),
            Text(_isArabic ? 'المظهر' : 'Appearance', style: SakeenahV4Type.section(palette)),
            const SizedBox(height: 8),
            ...themes.map((entry) => RadioListTile<SakeenahThemeMode>(
                  value: entry.$1,
                  groupValue: widget.themeMode,
                  activeColor: palette.copper,
                  contentPadding: EdgeInsets.zero,
                  title: Text(_isArabic ? entry.$2 : entry.$3),
                  onChanged: (value) {
                    if (value != null) widget.onThemeModeChanged(value);
                  },
                )),

            const SizedBox(height: 28),
            Text(
              _isArabic ? 'بياناتك والنسخ الاحتياطي' : 'Your data and backups',
              style: SakeenahV4Type.section(palette),
            ),
            const SizedBox(height: 8),
            Text(
              _isArabic
                  ? 'أنشئ ملف JSON يتضمن موضع القراءة وعلامات الآيات والأسماء المفضلة والأجزاء ومدة الختمة وخطتها وعدادات الأذكار المختارة والورد اليومي والقارئ واليوميات. يمكنك حفظه في ملفات الجهاز أو استعادته لاحقاً.'
                  : 'Create a JSON file with reading position, ayah bookmarks, favorite names, completed juz, Khatmah plan, selected dhikr counters, daily wird, reciter and journal entries. Save it to device storage and restore it later.',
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
                  ? 'النسخة يدوية ومحلية وليست مزامنة سحابية. لا تشمل حالياً سجل الحفظ المتباعد أو الأذكار الشخصية المخزنة في قاعدة أندرويد أو إعدادات الصلاة. الاستعادة تدمج السجلات المدعومة دون حذف العلامات واليوميات الحالية.'
                  : 'Backups are manual and local, not cloud sync. Spaced-repetition records, personal adhkar stored in the Android database, and prayer settings are not included yet. Restore merges supported records without deleting current bookmarks or journal entries.',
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

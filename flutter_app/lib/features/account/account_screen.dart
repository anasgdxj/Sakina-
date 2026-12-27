import 'package:flutter/material.dart';

import '../../core/bridge/android_native_bridge.dart';
import '../../core/theme/sakeenah_theme.dart';
import '../../design/sakeenah_v4_tokens.dart';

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
                    backgroundColor: palette.surfaceMuted,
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
              Text(_error!, style: SakeenahV4Type.meta(palette).copyWith(color: palette.carmine)),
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
                style: FilledButton.styleFrom(backgroundColor: palette.celestial),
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
          ],
        ),
      ),
    );
  }
}

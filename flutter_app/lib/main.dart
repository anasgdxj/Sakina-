import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/sakeenah_theme.dart';
import 'core/bridge/android_native_bridge.dart';
import 'app/sakeenah_v4_shell.dart';
import 'design/sakeenah_v4_tokens.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SakeenahFlutterApp());
}

class SakeenahFlutterApp extends StatefulWidget {
  final SakeenahThemeMode? initialThemeMode;

  const SakeenahFlutterApp({super.key, this.initialThemeMode});

  @override
  State<SakeenahFlutterApp> createState() => _SakeenahFlutterAppState();
}

class _SakeenahFlutterAppState extends State<SakeenahFlutterApp> {
  Locale _locale = const Locale('ar');
  SakeenahThemeMode _themeMode = SakeenahThemeMode.system;
  DateTime _themeClock = DateTime.now();
  Timer? _chronoTimer;
  late Future<Map<String, dynamic>> _legacyMigration;

  @override
  void initState() {
    super.initState();
    if (widget.initialThemeMode != null) {
      _themeMode = widget.initialThemeMode!;
    }
    _legacyMigration = AndroidNativeBridge.ensureLegacyNoorDataMigrated();
    _restoreUserPreferences();
    _chronoTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _themeClock = DateTime.now());
    });
  }

  @override
  void dispose() {
    _chronoTimer?.cancel();
    super.dispose();
  }

  Future<void> _restoreUserPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString('app_locale');
      final savedTheme = prefs.getString('app_theme_mode');
      if (!mounted) return;
      setState(() {
        if (savedLang != null && ['ar', 'en', 'tr'].contains(savedLang)) {
          _locale = Locale(savedLang);
        }
        if (savedTheme != null) {
          _themeMode = SakeenahThemeMode.fromId(savedTheme);
        }
      });
    } catch (_) {}
  }

  Future<void> _updateLocale(Locale locale) async {
    setState(() => _locale = locale);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_locale', locale.languageCode);
    } catch (_) {}
  }

  Future<void> _updateThemeMode(SakeenahThemeMode mode) async {
    setState(() => _themeMode = mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_theme_mode', mode.id);
    } catch (_) {}
  }

  ThemeMode get _resolvedThemeMode {
    return switch (_themeMode) {
      SakeenahThemeMode.clayLight => ThemeMode.light,
      SakeenahThemeMode.obsidianNight => ThemeMode.dark,
      SakeenahThemeMode.system =>
        SakeenahChronoColors.phaseAt(_themeClock) == SakeenahChronoPhase.night
            ? ThemeMode.dark
            : ThemeMode.light,
    };
  }

  ThemeData _buildMaterialTheme(Brightness brightness) {
    final palette = SakeenahV4Palette.fromChrono(
      mode: _themeMode,
      now: _themeClock,
    );
    final scheme = ColorScheme.fromSeed(
      seedColor: palette.copper,
      brightness: brightness,
    ).copyWith(
      primary: palette.copper,
      onPrimary: palette.canvas,
      secondary: palette.mineral,
      onSecondary: palette.canvas,
      tertiary: palette.copperSoft,
      surface: palette.surfaceRaised,
      onSurface: palette.ink,
      outline: palette.line,
      error: palette.negative,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: SakeenahV4Type.arabic,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvas,
      dividerColor: palette.line,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
      visualDensity: VisualDensity.standard,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.copper,
          foregroundColor: palette.canvas,
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: SakeenahV4Type.arabic,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.ink,
          minimumSize: const Size(64, 46),
          side: BorderSide(color: palette.line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
            fontFamily: SakeenahV4Type.arabic,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.copper,
          textStyle: const TextStyle(fontFamily: SakeenahV4Type.arabic),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surface,
        labelStyle: TextStyle(color: palette.inkMuted, fontFamily: SakeenahV4Type.arabic),
        hintStyle: TextStyle(color: palette.inkFaint, fontFamily: SakeenahV4Type.arabic),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: palette.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: palette.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: palette.copper, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surfaceRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surfaceRaised,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: palette.surfaceRaised,
        contentTextStyle: TextStyle(color: palette.ink, fontFamily: SakeenahV4Type.arabic),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: palette.line),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.copper,
        thumbColor: palette.copper,
        inactiveTrackColor: palette.line,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.surfaceRaised,
        textStyle: TextStyle(color: palette.ink, fontFamily: SakeenahV4Type.arabic),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(13),
          side: BorderSide(color: palette.line),
        ),
      ),
      splashFactory: InkSparkle.splashFactory,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = _locale.languageCode == 'ar';

    return MaterialApp(
      title: 'سَكِينَة',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('tr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: _resolvedThemeMode,
      theme: _buildMaterialTheme(Brightness.light),
      darkTheme: _buildMaterialTheme(Brightness.dark),
      builder: (context, child) {
        return Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: FutureBuilder<Map<String, dynamic>>(
        future: _legacyMigration,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _SakeenahMigrationScreen(isLoading: true);
          }
          if (snapshot.hasError) {
            return _SakeenahMigrationScreen(
              isLoading: false,
              error: snapshot.error.toString(),
              onRetry: () {
                setState(() {
                  _legacyMigration = AndroidNativeBridge.ensureLegacyNoorDataMigrated();
                });
              },
            );
          }
          return SakeenahV4Shell(
            locale: _locale,
            themeMode: _themeMode,
            onLocaleChanged: _updateLocale,
            onThemeModeChanged: _updateThemeMode,
          );
        },
      ),
    );
  }
}


class _SakeenahMigrationScreen extends StatelessWidget {
  final bool isLoading;
  final String? error;
  final VoidCallback? onRetry;

  const _SakeenahMigrationScreen({
    required this.isLoading,
    this.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'سَكِينَة',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 40),
                  Icon(
                    isLoading ? Icons.archive_outlined : Icons.shield_outlined,
                    size: 38,
                    color: colors.secondary,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isLoading
                        ? (isArabic ? 'نحفظ مساحتك قبل البداية' : 'Preserving your space before we begin')
                        : (isArabic ? 'تعذّر إكمال حفظ البيانات' : 'Data preservation needs another attempt'),
                    textAlign: TextAlign.start,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isLoading
                        ? (isArabic
                            ? 'نتحقق من بياناتك السابقة ونحتفظ بنسخة آمنة قبل فتح تجربة سكينة الجديدة.'
                            : 'We are verifying your previous data and keeping a safe archive before opening the new Sakeenah experience.')
                        : (isArabic
                            ? 'لم نغيّر بيانات المصدر. بقيت النسخة الاحتياطية محفوظة، ويمكن إعادة المحاولة بأمان.'
                            : 'Your source data was not changed. The backup remains available and this operation can be retried safely.'),
                    textAlign: TextAlign.start,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.7,
                    ),
                  ),
                  if (isLoading) ...[
                    const SizedBox(height: 28),
                    const LinearProgressIndicator(minHeight: 2),
                  ] else ...[
                    const SizedBox(height: 12),
                    Text(
                      error ?? '',
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.error,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: onRetry,
                      child: Text(isArabic ? 'إعادة المحاولة' : 'Try again'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

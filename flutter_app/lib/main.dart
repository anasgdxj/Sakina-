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
  ErrorWidget.builder = (details) {
    assert(() {
      debugPrint('Sakeenah rendering error: ${details.exception}');
      return true;
    }());
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ColoredBox(
        color: const Color(0xFF11191E),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Color(0xFFE1958D),
                    size: 34,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'حدث خطأ غير متوقع',
                    style: TextStyle(
                      color: Color(0xFFF4F1E9),
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.start,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'يمكنك العودة والمحاولة مجدداً.',
                    style: TextStyle(
                      color: Color(0xFFB6C0C9),
                      fontSize: 13,
                      height: 1.6,
                    ),
                    maxLines: 2,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  };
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
  SakeenahThemeMode _themeMode = SakeenahThemeMode.clayLight;
  SakeenahMaterialStyle _materialStyle = SakeenahMaterialStyle.glass;
  DateTime _themeClock = DateTime.now();
  Timer? _chronoTimer;
  bool _migrationPending = true;
  bool _migrationAttempting = false;
  String? _migrationError;

  @override
  void initState() {
    super.initState();
    if (widget.initialThemeMode != null) {
      _themeMode = widget.initialThemeMode!;
    }
    unawaited(_runLegacyMigration());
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

  Future<void> _runLegacyMigration() async {
    if (_migrationAttempting) return;
    if (mounted) {
      setState(() {
        _migrationAttempting = true;
        _migrationPending = true;
        _migrationError = null;
      });
    } else {
      _migrationAttempting = true;
    }

    try {
      await AndroidNativeBridge.ensureLegacyNoorDataMigrated().timeout(
        const Duration(seconds: 20),
        onTimeout: () => throw TimeoutException(
          'Legacy data preservation is taking longer than expected.',
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Sakeenah legacy data preservation did not complete: $error');
      debugPrintStack(stackTrace: stackTrace);
      _migrationError = error.toString();
    } finally {
      _migrationAttempting = false;
      if (mounted) {
        setState(() => _migrationPending = false);
      }
    }
  }

  Future<void> _restoreUserPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString('app_locale');
      final savedTheme = prefs.getString('app_theme_mode');
      final savedMaterial = prefs.getString('app_material_style');
      if (!mounted) return;
      setState(() {
        if (savedLang != null && ['ar', 'en', 'tr'].contains(savedLang)) {
          _locale = Locale(savedLang);
        }
        if (savedTheme != null) {
          _themeMode = SakeenahThemeMode.fromId(savedTheme);
        }
        _materialStyle = SakeenahMaterialStyle.fromId(savedMaterial);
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

  Future<void> _updateMaterialStyle(SakeenahMaterialStyle style) async {
    setState(() => _materialStyle = style);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_material_style', style.id);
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
      SakeenahThemeMode.system => ThemeMode.dark,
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
      materialTapTargetSize: MaterialTapTargetSize.padded,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.copper,
        selectionColor: palette.copper.withValues(alpha: 0.24),
        selectionHandleColor: palette.copper,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.copper,
          foregroundColor: palette.canvas,
          minimumSize: const Size(64, 48),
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
          minimumSize: const Size(64, 48),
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
      themeAnimationDuration: const Duration(milliseconds: 250),
      themeAnimationCurve: Curves.easeInOutCubic,
      theme: _buildMaterialTheme(Brightness.light),
      darkTheme: _buildMaterialTheme(Brightness.dark),
      builder: (context, child) {
        return Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: SakeenahV4Shell(
        locale: _locale,
        themeMode: _themeMode,
        materialStyle: _materialStyle,
        onMaterialStyleChanged: _updateMaterialStyle,
        onLocaleChanged: _updateLocale,
        onThemeModeChanged: _updateThemeMode,
        migrationPending: _migrationPending,
        migrationError: _migrationError,
        onRetryMigration: _runLegacyMigration,
      ),
    );
  }
}

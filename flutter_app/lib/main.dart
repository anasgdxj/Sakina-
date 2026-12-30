import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/sakeenah_theme.dart';
import 'core/theme/app_theme.dart';
import 'design/sakeenah_v4_tokens.dart';
import 'core/bridge/android_native_bridge.dart';
import 'features/countdown/app_gate.dart';
import 'features/countdown/data/ramadan_date_service.dart';
import 'app/sakeenah_v4_shell.dart';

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
  final bool ramadanGateEnabled;

  const SakeenahFlutterApp({
    super.key,
    this.initialThemeMode,
    this.ramadanGateEnabled = false,
  });

  @override
  State<SakeenahFlutterApp> createState() => _SakeenahFlutterAppState();
}

class _SakeenahFlutterAppState extends State<SakeenahFlutterApp> {
  Locale _locale = const Locale('ar');
  SakeenahThemeMode _themeMode = SakeenahThemeMode.clayLight;
  SakeenahMaterialStyle _materialStyle = SakeenahMaterialStyle.flat;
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
      if (mounted) setState(() {});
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
        // Material follows the selected appearance; the two controls are one mode.
        _materialStyle = _themeMode == SakeenahThemeMode.glass
            ? SakeenahMaterialStyle.glass
            : SakeenahMaterialStyle.flat;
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
    final nextMode = style == SakeenahMaterialStyle.glass
        ? SakeenahThemeMode.glass
        : (_themeMode == SakeenahThemeMode.obsidianNight
            ? SakeenahThemeMode.obsidianNight
            : SakeenahThemeMode.clayLight);
    setState(() {
      _themeMode = nextMode;
      _materialStyle = style;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_theme_mode', nextMode.id);
      await prefs.setString('app_material_style', style.id);
    } catch (_) {}
  }

  Future<void> _updateThemeMode(SakeenahThemeMode mode) async {
    final material = mode == SakeenahThemeMode.glass || mode == SakeenahThemeMode.system
        ? SakeenahMaterialStyle.glass
        : SakeenahMaterialStyle.flat;
    setState(() {
      _themeMode = mode;
      _materialStyle = material;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_theme_mode', mode.id);
      await prefs.setString('app_material_style', material.id);
    } catch (_) {}
  }

  ThemeMode get _resolvedThemeMode {
    return switch (_themeMode) {
      SakeenahThemeMode.clayLight => ThemeMode.light,
      SakeenahThemeMode.obsidianNight => ThemeMode.dark,
      SakeenahThemeMode.glass || SakeenahThemeMode.system => ThemeMode.light,
    };
  }

  ThemeData _buildMaterialTheme(Brightness brightness) {
    return brightness == Brightness.dark ? AppTheme.dark : AppTheme.light;
  }

  Widget _buildHome() {
    final home = SakeenahV4Shell(
      locale: _locale,
      themeMode: _themeMode,
      materialStyle: _materialStyle,
      onMaterialStyleChanged: _updateMaterialStyle,
      onLocaleChanged: _updateLocale,
      onThemeModeChanged: _updateThemeMode,
      migrationPending: _migrationPending,
      migrationError: _migrationError,
      onRetryMigration: _runLegacyMigration,
    );

    if (!widget.ramadanGateEnabled) return home;

    final transitionPalette = SakeenahV4Palette.fromChrono(
      mode: _themeMode,
      now: DateTime.now(),
    );

    return AppGate(
      dateService: RamadanDateService(),
      ramadanHome: home,
      isArabic: _locale.languageCode == 'ar',
      destinationBackgroundColor: transitionPalette.canvas,
      destinationSurfaceColor: transitionPalette.surface,
      destinationTextColor: transitionPalette.ink,
      destinationAccentColor: transitionPalette.copper,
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
      home: _buildHome(),

    );
  }
}

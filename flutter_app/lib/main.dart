import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/sakeenah_theme.dart';
import 'ui/screens/sakeenah_shell.dart';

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

  @override
  void initState() {
    super.initState();
    if (widget.initialThemeMode != null) {
      _themeMode = widget.initialThemeMode!;
    }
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
    final palette = SakeenahSanctuaryPalette.resolve(
      mode: _themeMode,
      platformBrightness: brightness,
      now: _themeClock,
    );
    final effectiveBrightness = palette.isDark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: palette.terracotta,
      brightness: effectiveBrightness,
    ).copyWith(
      primary: palette.celestial,
      secondary: palette.terracotta,
      tertiary: palette.carmine,
      surface: palette.surface,
      onSurface: palette.ink,
      outline: palette.hairline,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'IBMPlexSansArabic',
      brightness: effectiveBrightness,
      colorScheme: scheme,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      }),
      visualDensity: VisualDensity.standard,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontFamily: 'IBMPlexSansArabic', fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 46),
          side: BorderSide(color: palette.hairline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontFamily: 'IBMPlexSansArabic', fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.terracotta, width: 1.6),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.terracotta,
        thumbColor: palette.terracotta,
        inactiveTrackColor: palette.hairline,
      ),
      scaffoldBackgroundColor: palette.canvas,
      dividerColor: palette.hairline,
      chipTheme: ChipThemeData(
        selectedColor: sanctuaryChipSelectedBackground(palette),
        checkmarkColor: sanctuaryChipSelectedForeground(palette),
        labelStyle: TextStyle(fontFamily: 'IBMPlexSansArabic', color: palette.ink),
        secondaryLabelStyle: TextStyle(
          fontFamily: 'IBMPlexSansArabic',
          color: sanctuaryChipSelectedForeground(palette),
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
      home: SakeenahShell(
        currentLocale: _locale,
        themeMode: _themeMode,
        onLocaleChanged: _updateLocale,
        onThemeModeChanged: _updateThemeMode,
      ),
    );
  }
}

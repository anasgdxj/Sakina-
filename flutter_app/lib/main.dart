import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/sakeenah_theme.dart';
import 'ui/screens/sakeenah_shell.dart';

const _localePreferenceKey = 'app_locale';
const _themePreferenceKey = 'app_theme_mode';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Read preferences before the first frame. This prevents the app from briefly
  // starting in the default light theme and avoids racing a user's first change.
  Locale initialLocale = const Locale('ar');
  SakeenahThemeMode initialThemeMode = SakeenahThemeMode.clayLight;
  try {
    final prefs = await SharedPreferences.getInstance();
    final savedLang = prefs.getString(_localePreferenceKey);
    final savedTheme = prefs.getString(_themePreferenceKey);
    if (savedLang != null && const ['ar', 'en', 'tr'].contains(savedLang)) {
      initialLocale = Locale(savedLang);
    }
    if (savedTheme != null) {
      initialThemeMode = SakeenahThemeMode.fromId(savedTheme);
    }
  } catch (_) {
    // Keep safe defaults if local preferences cannot be read.
  }

  runApp(SakeenahFlutterApp(
    initialLocale: initialLocale,
    initialThemeMode: initialThemeMode,
  ));
}

class SakeenahFlutterApp extends StatefulWidget {
  final Locale initialLocale;
  final SakeenahThemeMode initialThemeMode;

  const SakeenahFlutterApp({
    super.key,
    this.initialLocale = const Locale('ar'),
    this.initialThemeMode = SakeenahThemeMode.clayLight,
  });

  @override
  State<SakeenahFlutterApp> createState() => _SakeenahFlutterAppState();
}

class _SakeenahFlutterAppState extends State<SakeenahFlutterApp> {
  late Locale _locale = widget.initialLocale;
  late SakeenahThemeMode _themeMode = widget.initialThemeMode;

  Future<void> _updateLocale(Locale locale) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_localePreferenceKey, locale.languageCode);
    } catch (_) {
      // Keep the selected locale for this session if storage is unavailable.
    }
    if (!mounted) return;
    setState(() => _locale = locale);
  }

  Future<void> _updateThemeMode(SakeenahThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themePreferenceKey, mode.id);
    } catch (_) {
      // Keep the selected theme for this session if storage is unavailable.
    }
    if (!mounted) return;
    setState(() => _themeMode = mode);
  }

  ThemeData _buildMaterialTheme(Brightness brightness) {
    final palette = SakeenahSanctuaryPalette.resolve(
      mode: brightness == Brightness.dark
          ? SakeenahThemeMode.obsidianNight
          : SakeenahThemeMode.clayLight,
      platformBrightness: brightness,
    );

    final scheme = ColorScheme.fromSeed(
      seedColor: palette.terracotta,
      brightness: brightness,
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
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.canvas,
      dividerColor: palette.hairline,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRtl = _locale.languageCode == 'ar';

    return MaterialApp(
      title: 'سَكِينَة — Sakeenah',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: const [Locale('ar'), Locale('en'), Locale('tr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: switch (_themeMode) {
        SakeenahThemeMode.clayLight => ThemeMode.light,
        SakeenahThemeMode.obsidianNight => ThemeMode.dark,
        SakeenahThemeMode.system => ThemeMode.system,
      },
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

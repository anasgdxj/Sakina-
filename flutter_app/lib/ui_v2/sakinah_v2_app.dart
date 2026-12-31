import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/launch_experience.dart';
import 'screens/mushaf_reader_screen.dart';
import 'screens/prayer_qibla_sheet.dart';
import 'screens/sakinah_moment_screen.dart';
import 'screens/settings_v2_screen.dart';
import 'screens/today_canvas_screen.dart';
import 'screens/wirdi_screen.dart';
import 'screens/zad_screen.dart';
import 'services/sakinah_v2_controller.dart';
import 'theme/sakinah_tokens.dart';
import 'widgets/sakinah_nav_bar.dart';

class SakinahV2App extends StatefulWidget {
  const SakinahV2App({super.key});

  @override
  State<SakinahV2App> createState() => _SakinahV2AppState();
}

class _SakinahV2AppState extends State<SakinahV2App> {
  final SakinahV2Controller _controller = SakinahV2Controller();

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  ThemeData _buildTheme(SakinahPalette palette) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme.fromSeed(
      seedColor: palette.accent,
      brightness: brightness,
    ).copyWith(
      primary: palette.accent,
      secondary: palette.accent,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      outline: palette.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: SakinahType.uiFont,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.background,
      dividerColor: palette.divider,
      extensions: [palette],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final palette = SakinahPalette.resolve(
          mode: _controller.surfaceMode,
          isMishkat: _controller.mishkatEnabled,
        );
        final isRtl = _controller.isArabic;

        return MaterialApp(
          title: 'سَكِينَة',
          debugShowCheckedModeBanner: false,
          locale: _controller.locale,
          supportedLocales: const [Locale('ar'), Locale('en'), Locale('tr')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: _buildTheme(palette),
          builder: (context, child) {
            return Directionality(
              textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: SakinahLaunchGate(controller: _controller),
        );
      },
    );
  }
}

class SakinahV2Shell extends StatefulWidget {
  final SakinahV2Controller controller;
  final VoidCallback onReplayIntroduction;

  const SakinahV2Shell({
    required this.controller,
    required this.onReplayIntroduction,
  });

  @override
  State<SakinahV2Shell> createState() => SakinahV2ShellState();
}

class SakinahV2ShellState extends State<SakinahV2Shell> {
  int _tabIndex = 0;

  void _openSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnimatedBuilder(
          animation: widget.controller,
          builder: (_, __) => SettingsV2Screen(
            controller: widget.controller,
            onOpenZad: () => setState(() => _tabIndex = 3),
            onReplayIntroduction: widget.onReplayIntroduction,
          ),
        ),
      ),
    );
  }

  void _openMoment(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => SakinahMomentScreen(
          languageCode: widget.controller.lang,
          onCompleteToMushaf: () => setState(() => _tabIndex = 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SakinahBackdrop(
        child: IndexedStack(
          index: _tabIndex,
          children: [
            TodayCanvasScreen(
              controller: widget.controller,
              onOpenMoment: () => _openMoment(context),
              onOpenMushaf: () => setState(() => _tabIndex = 1),
              onOpenWirdi: () => setState(() => _tabIndex = 2),
              onOpenSettings: () => _openSettings(context),
              onOpenPrayerQibla: () =>
                  PrayerQiblaSheet.show(context, controller: widget.controller),
            ),
            MushafReaderScreen(controller: widget.controller),
            WirdiScreen(controller: widget.controller),
            ZadScreen(
              controller: widget.controller,
              onOpenPrayerQibla: () =>
                  PrayerQiblaSheet.show(context, controller: widget.controller),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SakinahNavBar(
        currentIndex: _tabIndex,
        languageCode: widget.controller.lang,
        onTap: (index) => setState(() => _tabIndex = index),
      ),
    );
  }
}

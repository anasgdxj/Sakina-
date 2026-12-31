import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screens/launch_experience.dart';
import 'services/sakinah_v2_controller.dart';
import 'theme/sakinah_tokens.dart';

class SakinahV2App extends StatefulWidget {
  const SakinahV2App({super.key});

  @override
  State<SakinahV2App> createState() => _SakinahV2AppState();
}

class _SakinahV2AppState extends State<SakinahV2App> {
  final SakinahV2Controller _controller = SakinahV2Controller();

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
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
        modalBarrierColor: Colors.black.withValues(alpha: 0.78),
        surfaceTintColor: Colors.transparent,
        elevation: 24,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
      ),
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


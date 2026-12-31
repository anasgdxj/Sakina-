import 'package:flutter/material.dart';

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
import 'widgets/sakinah_floating_island.dart';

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
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          SakinahBackdrop(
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
          Positioned(
            top: 5,
            left: 0,
            right: 0,
            child: Center(
              child: SakinahFloatingIsland(controller: widget.controller),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SakinahNavBar(
        currentIndex: _tabIndex,
        languageCode: widget.controller.lang,
        onTap: (index) => setState(() => _tabIndex = index),
      ),
    );
  }
}

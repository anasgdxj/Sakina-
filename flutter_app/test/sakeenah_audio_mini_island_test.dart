import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/audio/sakeenah_audio_mini_island.dart';

void main() {
  testWidgets('glass audio island displays live position and playback controls',
      (tester) async {
    var opened = 0;
    var toggled = 0;
    var stopped = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SakeenahAudioMiniIsland(
              palette: SakeenahV4Palette.glass,
              materialStyle: SakeenahMaterialStyle.glass,
              isArabic: true,
              surahNumber: 2,
              ayahNumber: 3,
              isPlaying: true,
              isBuffering: false,
              onOpen: () => opened++,
              onToggle: () => toggled++,
              onStop: () => stopped++,
            ),
          ),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('التلاوة الجارية'), findsOneWidget);
    expect(find.text('سورة ٢  ·  آية ٣'), findsOneWidget);

    await tester.tap(find.byTooltip('إيقاف مؤقت'));
    await tester.tap(find.byTooltip('إيقاف التلاوة'));
    await tester.tap(find.byKey(const ValueKey('audio-island-open')));

    expect(opened, 1);
    expect(toggled, 1);
    expect(stopped, 1);
  });

  testWidgets('flat audio island has no blur and reports buffering',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SakeenahAudioMiniIsland(
              palette: SakeenahV4Palette.dark,
              materialStyle: SakeenahMaterialStyle.flat,
              isArabic: false,
              surahNumber: 18,
              ayahNumber: 10,
              isPlaying: false,
              isBuffering: true,
              onOpen: () {},
              onToggle: () {},
              onStop: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Surah 18  ·  Ayah 10'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byTooltip('Resume recitation'), findsNothing);
  });
}

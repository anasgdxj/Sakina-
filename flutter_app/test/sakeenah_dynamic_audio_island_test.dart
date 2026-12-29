import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/app/sakeenah_v4_shell.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/worship/worship_screen.dart';

void main() {
  group('Sakeenah dynamic recitation island', () {
    testWidgets('shows the active surah and provides playback controls', (tester) async {
      var toggleCount = 0;
      var stopCount = 0;
      var openCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SakeenahDynamicAudioIsland(
              state: const <String, dynamic>{
                'activeSurahNumber': 18,
                'activeAyahNumber': 23,
                'isPlaying': true,
                'isBuffering': false,
              },
              palette: SakeenahV4Palette.light,
              isArabic: true,
              materialStyle: SakeenahMaterialStyle.glass,
              onToggle: () => toggleCount++,
              onStop: () => stopCount++,
              onOpen: () => openCount++,
            ),
          ),
        ),
      );

      expect(find.text('تلاوة القرآن'), findsOneWidget);
      expect(find.text('سورة 18 · الآية 23'), findsOneWidget);
      expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);

      await tester.tap(find.byTooltip('إيقاف مؤقت'));
      await tester.tap(find.byTooltip('إنهاء التلاوة'));
      expect(toggleCount, 1);
      expect(stopCount, 1);

      await tester.tap(find.text('تلاوة القرآن'));
      expect(openCount, 1);
    });

    testWidgets('uses an opaque surface without blur in flat mode', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SakeenahDynamicAudioIsland(
              state: const <String, dynamic>{
                'activeSurahNumber': 1,
                'activeAyahNumber': 1,
                'isPlaying': false,
                'isBuffering': false,
              },
              palette: SakeenahV4Palette.light,
              isArabic: true,
              materialStyle: SakeenahMaterialStyle.flat,
              onToggle: () {},
              onStop: () {},
              onOpen: () {},
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.byTooltip('استئناف التلاوة'), findsOneWidget);
    });

    testWidgets('does not render when there is no active surah', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SakeenahDynamicAudioIsland(
              state: const <String, dynamic>{
                'activeSurahNumber': 0,
                'activeAyahNumber': 0,
                'isPlaying': false,
                'isBuffering': false,
              },
              palette: SakeenahV4Palette.light,
              isArabic: true,
              materialStyle: SakeenahMaterialStyle.glass,
              onToggle: () {},
              onStop: () {},
              onOpen: () {},
            ),
          ),
        ),
      );

      expect(find.text('تلاوة القرآن'), findsNothing);
    });
  });

  testWidgets('the Adhkar tile spans the phone content width', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorshipScreen(
            palette: SakeenahV4Palette.light,
            isArabic: true,
            onOpenQuran: () {},
            onOpenAdhkar: () {},
            onOpenTasbih: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final tileSize = tester.getSize(
      find.byKey(const ValueKey<String>('worship-adhkar-tile')),
    );
    expect(tileSize.width, closeTo(346, 0.5));
    expect(tileSize.height, 112);
  });
}

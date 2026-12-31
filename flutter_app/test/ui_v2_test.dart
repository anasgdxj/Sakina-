import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/data/full_quran_corpus.dart';
import 'package:sakeenah/ui_v2/sakinah_v2_shell.dart';
import 'package:sakeenah/ui_v2/services/sakinah_v2_controller.dart';
import 'package:sakeenah/ui_v2/services/ramadan_countdown_service.dart';
import 'package:sakeenah/ui_v2/theme/sakinah_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('KFGQPC offline corpus contains all 114 surahs and 6236 ayahs', () async {
    final surahs = await FullQuranCorpus.load();
    expect(surahs, hasLength(114));
    expect(surahs.first.number, 1);
    expect(surahs.last.number, 114);
    expect(
      surahs.fold<int>(0, (total, surah) => total + surah.ayahs.length),
      6236,
    );
    expect(surahs.first.ayahs, hasLength(7));
    expect(surahs.last.ayahs, hasLength(6));
    expect(surahs[1].ayahs.first.globalNumber, 8);
    expect(surahs.last.ayahs.last.globalNumber, 6236);
    final globalNumbers = surahs
        .expand((surah) => surah.ayahs)
        .map((ayah) => ayah.globalNumber)
        .toList(growable: false);
    expect(globalNumbers, List<int>.generate(6236, (index) => index + 1));
  });

  test('Strict mode separation: light, dark, glass, and mishkat palettes', () {
    final light = SakinahPalette.resolve(
      mode: SakinahSurfaceMode.light,
      isMishkat: false,
    );
    expect(light.background, const Color(0xFFF5F5F7));
    expect(light.surface, const Color(0xFFFFFFFF));
    expect(light.border, const Color(0x0C000000));
    expect(light.accent, const Color(0xFF8C6A32));
    expect(light.useGlass, isFalse);
    expect(light.isDark, isFalse);

    final dark = SakinahPalette.resolve(
      mode: SakinahSurfaceMode.dark,
      isMishkat: false,
    );
    expect(dark.background, const Color(0xFF0C0D10));
    expect(dark.surface, const Color(0xFF16181D));
    expect(dark.border, const Color(0x0FFFFFFF));
    expect(dark.accent, const Color(0xFFE8CFA0));
    expect(dark.useGlass, isFalse);
    expect(dark.isDark, isTrue);

    final glass = SakinahPalette.resolve(
      mode: SakinahSurfaceMode.glass,
      isMishkat: false,
    );
    expect(glass.useGlass, isTrue);

    final mishkat = SakinahPalette.resolve(
      mode: SakinahSurfaceMode.dark,
      isMishkat: true,
    );
    expect(mishkat.isMishkat, isTrue);
    expect(mishkat.background, const Color(0xFF0A0F1C));
    expect(mishkat.accent, const Color(0xFFE6CF9E));
  });

  test('RamadanCountdownService transitions automatically and never stalls at 0', () {
    // Before Ramadan 1448 AH (starts 2027-02-08)
    final before = RamadanCountdownService.compute(DateTime(2026, 12, 31));
    expect(before.hijriYear, 1448);
    expect(before.phase, RamadanPhase.beforeRamadan);
    expect(before.daysRemaining, 39);

    // Inside Ramadan 1448 AH -> switches to Eid al-Fitr countdown
    final inside = RamadanCountdownService.compute(DateTime(2027, 2, 15));
    expect(inside.hijriYear, 1448);
    expect(inside.phase, RamadanPhase.inRamadan);
    expect(inside.currentRamadanDay, 8);
    expect(inside.daysRemaining, 23);

    // On Eid 1448 AH -> rolls to 1449 AH
    final eid = RamadanCountdownService.compute(DateTime(2027, 3, 10));
    expect(eid.hijriYear, 1449);
    expect(eid.phase, RamadanPhase.eidAlFitr);
    expect(eid.daysRemaining, greaterThan(0));

    // Far future year -> dynamic lunar projection, never 0
    final future = RamadanCountdownService.compute(DateTime(2033, 6, 1));
    expect(future.daysRemaining, greaterThan(0));
  });

  testWidgets('SakinahV2Shell renders 4 tabs and navigates cleanly', (tester) async {
    final controller = SakinahV2Controller();
    addTearDown(controller.dispose);
    final palette = SakinahPalette.resolve(
      mode: SakinahSurfaceMode.light,
      isMishkat: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [palette]),
        home: SakinahV2Shell(
          controller: controller,
          onReplayIntroduction: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('اليوم'), findsWidgets);
    expect(find.text('المصحف'), findsOneWidget);
    expect(find.text('وِردي'), findsOneWidget);
    expect(find.text('الزاد'), findsOneWidget);

    await tester.tap(find.text('المصحف'));
    await tester.pumpAndSettle();
    expect(find.text('سورة الفاتحة'), findsWidgets);
    final expectedFirstAyah = (await FullQuranCorpus.load()).first.ayahs.first.uthmaniText;
    final mushafParagraph = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((widget) => widget.text.toPlainText())
        .firstWhere((text) => text.contains(expectedFirstAyah));
    expect(mushafParagraph, contains(expectedFirstAyah));
    expect(mushafParagraph, contains('ٱلۡحَمۡدُ'));
    expect(mushafParagraph, isNot(contains('\\n')));
    expect(find.text('تشغيل السورة كاملة'), findsOneWidget);

    await tester.tap(find.text('وِردي'));
    await tester.pumpAndSettle();
    expect(find.text('حلقة السكينة اليومية'), findsOneWidget);

    await tester.tap(find.text('الزاد'));
    await tester.pumpAndSettle();
    expect(find.text('آية على مقاس يومك'), findsOneWidget);
  });
  testWidgets('context reminder stays clear of the RTL day header on compact screens', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() async => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({
      'sakinah_floating_island_style_v1': 22,
    });

    final controller = SakinahV2Controller();
    addTearDown(controller.dispose);
    final palette = SakinahPalette.resolve(
      mode: SakinahSurfaceMode.light,
      isMishkat: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [palette]),
        home: SakinahV2Shell(
          controller: controller,
          onReplayIntroduction: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final header = tester.getRect(find.text('اليوم').first);
    final reminder = tester.getRect(find.text('تذكير سياقي'));
    expect(reminder.top, greaterThan(header.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('floating style picker blocks the background with an opaque modal', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() async => tester.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({
      'sakinah_floating_island_style_v1': 22,
    });

    final controller = SakinahV2Controller();
    addTearDown(controller.dispose);
    final palette = SakinahPalette.resolve(
      mode: SakinahSurfaceMode.light,
      isMishkat: false,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [palette]),
        home: SakinahV2Shell(
          controller: controller,
          onReplayIntroduction: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('sakinah-island-controls')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sakinah-island-style-picker')));
    await tester.pumpAndSettle();

    expect(find.text('أنماط الأذكار العائمة'), findsOneWidget);
    final barriers = tester.widgetList<ModalBarrier>(find.byType(ModalBarrier)).toList();
    expect(barriers, isNotEmpty);
    expect(barriers.last.dismissible, isFalse);
    expect(barriers.last.color!.opacity, greaterThanOrEqualTo(0.78));

    final sheets = tester.widgetList<BottomSheet>(find.byType(BottomSheet)).toList();
    expect(sheets, isNotEmpty);
    expect(sheets.last.backgroundColor, palette.surface);
    expect(tester.takeException(), isNull);
  });

}

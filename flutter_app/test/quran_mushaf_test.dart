import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/data/quran_asset_repository.dart';
import 'package:sakeenah/ui/screens/quran_reader_screen.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  await load('IBMPlexSansArabic', [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]);
  await load('Amiri', ['assets/fonts/Amiri-Regular.ttf', 'assets/fonts/Amiri-Bold.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    await load('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  }
}

Widget _host({required int surah, bool dark = false, ValueChanged<int>? onSelect}) {
  final palette = SakeenahSanctuaryPalette.resolve(
    mode: dark ? SakeenahThemeMode.obsidianNight : SakeenahThemeMode.clayLight,
    platformBrightness: dark ? Brightness.dark : Brightness.light,
  );
  return MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar')],
    theme: ThemeData(fontFamily: 'IBMPlexSansArabic'),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: QuranReaderScreen(
          palette: palette,
          isArabic: true,
          selectedSurahNumber: surah,
          isAudioPlaying: false,
          playingSurah: 0,
          playingAyah: 0,
          audioErrorMessage: null,
          onDismissAudioError: () {},
          onSelectSurah: onSelect ?? (_) {},
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mushaf page index covers 604 pages in order', () async {
    final starts = await QuranAssetRepository.loadPageStarts();
    expect(starts.length, 604);
    expect(starts.first, (surah: 1, ayah: 1));
    expect(starts[49], (surah: 3, ayah: 1));
    expect(starts.last, (surah: 112, ayah: 1));
  });

  testWidgets('quran renders as swipeable mushaf pages and records the page entered', (tester) async {
    AndroidNativeBridge.androidOverrideForTesting = false;
    addTearDown(() => AndroidNativeBridge.androidOverrideForTesting = null);
    SharedPreferences.setMockInitialValues({});
    await _loadFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.aistudio.sakeenah/audio_download'),
      (call) async => null,
    );
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final selected = <int>[];
    tester.view.viewPadding = const FakeViewPadding(top: 60, bottom: 60);
    tester.view.padding = const FakeViewPadding(top: 60, bottom: 60);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: _host(surah: 2, onSelect: selected.add)));
    for (var i = 0; i < 20 && find.byType(PageView).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byType(SafeArea), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('المصحف الشريف')).dy,
      greaterThanOrEqualTo(24),
    );
    expect(
      tester.getBottomRight(find.byType(PageView)).dy,
      lessThanOrEqualTo(776),
    );
    expect(find.byType(PageView), findsOneWidget);
    // Surah 2 starts on mushaf page 2, shown with its Arabic-Indic number.
    expect(find.textContaining('صفحة ٢ من ٦٠٤'), findsOneWidget);
    final loadedSurahs = await QuranAssetRepository.load();
    expect(
      loadedSurahs[1].ayahs.first.uthmaniText,
      isNot(startsWith('بِسْمِ ٱللَّهِ')),
      reason: 'The opening Basmala is rendered as the Mushaf heading, not repeated inside ayah 1.',
    );

    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    final today = DateTime.now();
    final dateKey = '${today.year.toString().padLeft(4, '0')}-'
        '${today.month.toString().padLeft(2, '0')}-'
        '${today.day.toString().padLeft(2, '0')}';
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getStringList('quran_read_pages_v1_$dateKey'),
      contains('2'),
      reason: 'The initial visible page must be counted in today’s reading.',
    );

    // Swiping left (right-to-left book) turns to the next page.
    await tester.drag(find.byType(PageView), const Offset(250, 0));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('صفحة ٣ من ٦٠٤'), findsOneWidget);

    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    expect(
      preferences.getStringList('quran_read_pages_v1_$dateKey'),
      containsAll(['2', '3']),
      reason: 'The initial page and the newly entered page must be counted.',
    );

    final dir = Directory('/tmp/mushaf_shots')..createSync(recursive: true);
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('${dir.path}/page3.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}

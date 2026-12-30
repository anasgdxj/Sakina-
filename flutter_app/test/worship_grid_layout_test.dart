import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/worship/worship_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the six Worship destinations form an equal 2x3 grid', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var tasbihOpened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: WorshipScreen(
              palette: SakeenahV4Palette.light,
              isArabic: true,
              materialStyle: SakeenahMaterialStyle.glass,
              onOpenQuran: () {},
              onOpenAdhkar: () {},
              onOpenTasbih: () => tasbihOpened = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    const tileKeys = [
      'worship-tile-mushaf',
      'worship-tile-khatmah',
      'worship-tile-prayer',
      'worship-tile-hifz',
      'worship-tile-adhkar',
      'worship-tile-tasbih',
    ];
    final sizes = [
      for (final key in tileKeys)
        tester.getSize(find.byKey(ValueKey<String>(key))),
    ];
    for (final size in sizes.skip(1)) {
      expect(size.width, closeTo(sizes.first.width, 0.01));
      expect(size.height, closeTo(sizes.first.height, 0.01));
    }

    final tasbihTile = find.byKey(const ValueKey<String>('worship-tile-tasbih'));
    await tester.ensureVisible(tasbihTile);
    await tester.tap(tasbihTile);
    expect(tasbihOpened, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}

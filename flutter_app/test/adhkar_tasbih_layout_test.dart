import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';
import 'package:sakeenah/core/theme/sakeenah_theme.dart';
import 'package:sakeenah/ui/screens/adhkar_tasbih_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AndroidNativeBridge.androidOverrideForTesting = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AndroidNativeBridge.androidOverrideForTesting = null;
  });

  testWidgets(
    'Adhkar & Tasbih leaves only compact clearance above the fixed navigation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final palette = SakeenahSanctuaryPalette.resolve(
        mode: SakeenahThemeMode.clayLight,
        platformBrightness: Brightness.light,
        now: DateTime(2026, 12, 27, 11),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdhkarTasbihScreen(
              palette: palette,
              isArabic: true,
              tasbihCount: 0,
              smartHapticsEnabled: false,
              onIncrementTasbih: () {},
              onResetTasbih: () {},
            ),
            bottomNavigationBar: const SizedBox(height: 76),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final mainList = tester.widget<ListView>(find.byType(ListView).first);
      expect(
        mainList.padding,
        const EdgeInsets.fromLTRB(20, 14, 20, 16),
      );
      expect(tester.takeException(), isNull);
    },
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/ui_v2/screens/launch_experience.dart';
import 'package:sakeenah/ui_v2/theme/sakinah_tokens.dart';

void main() {
  final palette = SakinahPalette.resolve(
    mode: SakinahSurfaceMode.light,
    isMishkat: false,
  );

  testWidgets('Sakinah onboarding advances through both introduction screens', (tester) async {
    var completed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [palette]),
        home: SakinahOnboardingScreen(
          languageCode: 'ar',
          onComplete: () => completed = true,
        ),
      ),
    );

    expect(find.text('عبادتك… بهدوءٍ أقرب إلى قلبك'), findsOneWidget);
    expect(find.text('متابعة'), findsOneWidget);

    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();

    expect(find.text('اقرأ، واظب، واكتشف'), findsOneWidget);
    expect(find.text('ابدأ رحلتك'), findsOneWidget);

    await tester.tap(find.text('ابدأ رحلتك'));
    await tester.pump();

    expect(completed, isTrue);
  });

  testWidgets('Sakinah animated splash renders its brand identity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [palette]),
        home: const SakinahAnimatedSplash(),
      ),
    );

    await tester.pump();
    expect(find.text('سَكِينَة'), findsWidgets);
    expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
  });
}

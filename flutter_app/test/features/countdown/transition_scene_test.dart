import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:sakeenah/features/countdown/data/transition_preferences.dart';
import 'package:sakeenah/features/countdown/presentation/transition_scene.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('transition duration is exactly four seconds', () {
    final scene = TransitionScene(onFinished: () {});
    expect(scene.duration, const Duration(seconds: 4));
  });

  test('transition sound is enabled by default and can be disabled', () async {
    expect(await TransitionPreferences.loadSoundEnabled(), isTrue);

    await TransitionPreferences.saveSoundEnabled(false);

    expect(await TransitionPreferences.loadSoundEnabled(), isFalse);
  });

  testWidgets('shows both Arabic greetings and finishes after four seconds', (tester) async {
    var finished = false;

    await tester.pumpWidget(
      MaterialApp(
        home: TransitionScene(
          onFinished: () => finished = true,
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 3999));
    expect(finished, isFalse);

    await tester.pump(const Duration(milliseconds: 101));
    await tester.pump();

    expect(finished, isTrue);
    expect(find.text('رمضان مبارك'), findsOneWidget);
    expect(find.text('أهلًا بك في عالم سكينة'), findsOneWidget);
  });
}

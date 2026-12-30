import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakeenah/features/countdown/app_gate.dart';
import 'package:sakeenah/features/countdown/data/ramadan_date_service.dart';
import 'package:sakeenah/features/countdown/presentation/countdown_screen.dart';
import 'package:sakeenah/features/countdown/presentation/transition_scene.dart';
import 'package:sakeenah/features/ramadan_home/ramadan_home.dart';

class _FixedRemoteConfig implements RamadanRemoteConfigSource {
  final String isoDate;

  const _FixedRemoteConfig(this.isoDate);

  @override
  Future<String?> fetchRamadanStartIso({
    required String key,
    required String defaultValue,
  }) async {
    return isoDate;
  }
}

Future<void> _pumpGateUntilReady(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump();
}

AppGate _createGate({
  required DateTime Function() clock,
  required DateTime startDate,
  required Duration transitionDuration,
  bool developerModeEnabled = false,
}) {
  final service = RamadanDateService(
    remoteConfigSource: _FixedRemoteConfig(startDate.toIso8601String()),
  );

  return AppGate(
    dateService: service,
    ramadanHome: const Scaffold(
      body: Center(child: Text('محتوى رمضان')),
    ),
    clock: clock,
    transitionDuration: transitionDuration,
    developerModeEnabled: developerModeEnabled,
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('countdown shows four units and updates every second', (tester) async {
    var now = DateTime(2027, 2, 8, 0, 0, 2);
    final startDate = now.add(const Duration(seconds: 2));

    await tester.pumpWidget(
      MaterialApp(
        home: CountdownScreen(
          startDate: startDate,
          clock: () => now,
        ),
      ),
    );

    expect(find.text('02'), findsOneWidget);
    expect(find.text('أيام'), findsOneWidget);
    expect(find.text('ساعات'), findsOneWidget);
    expect(find.text('دقائق'), findsOneWidget);
    expect(find.text('ثوانٍ'), findsOneWidget);

    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('01'), findsOneWidget);
  });

  testWidgets('moves from countdown to transition and then Ramadan home', (tester) async {
    final startDate = DateTime(2027, 2, 8);
    var now = startDate.subtract(const Duration(seconds: 2));

    await tester.pumpWidget(
      MaterialApp(
        home: _createGate(
          clock: () => now,
          startDate: startDate,
          transitionDuration: const Duration(milliseconds: 250),
        ),
      ),
    );
    await _pumpGateUntilReady(tester);

    expect(find.byType(CountdownScreen), findsOneWidget);
    expect(find.byType(TransitionScene), findsNothing);
    expect(find.byType(RamadanHome), findsNothing);

    now = startDate;
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();

    expect(find.byType(CountdownScreen), findsNothing);
    expect(find.byType(TransitionScene), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 251));
    await tester.pump();

    expect(find.byType(TransitionScene), findsNothing);
    expect(find.byType(RamadanHome), findsOneWidget);
    expect(find.text('محتوى رمضان'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getBool(RamadanDateService.seenTransitionPreferenceKey),
      isTrue,
    );
  });

  testWidgets('skips the transition after seen_transition has been saved', (tester) async {
    final startDate = DateTime(2027, 2, 8);
    SharedPreferences.setMockInitialValues({
      RamadanDateService.seenTransitionPreferenceKey: true,
    });

    await tester.pumpWidget(
      MaterialApp(
        home: _createGate(
          clock: () => startDate,
          startDate: startDate,
          transitionDuration: const Duration(milliseconds: 250),
        ),
      ),
    );
    await _pumpGateUntilReady(tester);

    expect(find.byType(TransitionScene), findsNothing);
    expect(find.byType(RamadanHome), findsOneWidget);
  });

  testWidgets('long-pressing the logo sets a developer preview 15 seconds ahead', (tester) async {
    final startDate = DateTime(2027, 2, 8, 12);
    var now = DateTime(2027, 2, 8);
    await tester.pumpWidget(
      MaterialApp(
        home: _createGate(
          clock: () => now,
          startDate: startDate,
          transitionDuration: const Duration(milliseconds: 200),
          developerModeEnabled: true,
        ),
      ),
    );
    await _pumpGateUntilReady(tester);

    expect(find.byType(CountdownScreen), findsOneWidget);
    await tester.longPress(find.byKey(const Key('ramadan-countdown-logo')));
    await tester.pump();

    final countdown = tester.widget<CountdownScreen>(
      find.byType(CountdownScreen),
    );
    expect(countdown.startDate, now.add(const Duration(seconds: 15)));

    now = now.add(const Duration(seconds: 15));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    await tester.pump();

    expect(find.byType(TransitionScene), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getBool(RamadanDateService.seenTransitionPreferenceKey),
      isNull,
      reason: 'A developer preview must not consume the real Ramadan transition.',
    );

    await tester.pump(const Duration(milliseconds: 201));
    await tester.pump();
    expect(find.byType(RamadanHome), findsOneWidget);
  });

  testWidgets('developer preview is inert when developer mode is disabled', (tester) async {
    final startDate = DateTime(2027, 2, 8, 12);
    var now = DateTime(2027, 2, 8);
    await tester.pumpWidget(
      MaterialApp(
        home: _createGate(
          clock: () => now,
          startDate: startDate,
          transitionDuration: const Duration(milliseconds: 200),
          developerModeEnabled: false,
        ),
      ),
    );
    await _pumpGateUntilReady(tester);

    await tester.longPress(find.byKey(const Key('ramadan-countdown-logo')));
    await tester.pump();

    final countdown = tester.widget<CountdownScreen>(
      find.byType(CountdownScreen),
    );
    expect(countdown.startDate, startDate);
    expect(find.byType(CountdownScreen), findsOneWidget);
  });
}

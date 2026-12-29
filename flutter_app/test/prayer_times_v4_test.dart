import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sakeenah/design/sakeenah_v4_tokens.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_location_service.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_models.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_notification_service.dart';
import 'package:sakeenah/features/worship/prayer/data/prayer_preferences_store.dart';
import 'package:sakeenah/features/worship/prayer/prayer_times_screen.dart';

class _MemoryPrayerPreferencesStore extends PrayerPreferencesStore {
  PrayerSettings settings;

  _MemoryPrayerPreferencesStore(this.settings);

  @override
  Future<PrayerSettings> load() async => settings;

  @override
  Future<void> save(PrayerSettings next) async {
    settings = next;
  }
}

class _CountingLocationService extends PrayerLocationService {
  int requests = 0;

  @override
  Future<PrayerSettings> currentLocationSettings(
    PrayerSettings previous, {
    required bool isArabic,
  }) async {
    requests++;
    return previous;
  }
}

class _CountingNotificationService extends PrayerNotificationService {
  int permissionRequests = 0;
  int scheduleCalls = 0;

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> syncSchedule(
    PrayerSettings settings, {
    required bool isArabic,
    DateTime? now,
  }) async {
    scheduleCalls++;
  }
}

Future<void> _pumpPrayerScreen(WidgetTester tester) async {
  for (var index = 0; index < 20; index++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Widget _screen(
  _MemoryPrayerPreferencesStore store, {
  _CountingLocationService? locationService,
  _CountingNotificationService? notificationService,
}) =>
    MaterialApp(
      home: PrayerTimesScreen(
        palette: SakeenahV4Palette.light,
        isArabic: true,
        preferencesStore: store,
        locationService: locationService,
        notificationService: notificationService,
      ),
    );

Future<void> _scrollToCitySettings(WidgetTester tester) async {
  final scrollable = find.byType(Scrollable).first;
  final target = find.text('اختيار المدينة يدويًا');
  for (var index = 0; index < 8 && target.evaluate().isEmpty; index++) {
    await tester.drag(scrollable, const Offset(0, -320));
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows next prayer, five prayer schedule and Ramadan special times',
      (tester) async {
    final store = _MemoryPrayerPreferencesStore(
      PrayerSettings.initial.copyWith(isConfigured: true),
    );

    await tester.pumpWidget(_screen(store));
    await _pumpPrayerScreen(tester);

    expect(find.text('الصلاة'), findsWidgets);
    expect(find.text('إسطنبول'), findsOneWidget);
    expect(find.text('الصلاة القادمة'), findsOneWidget);
    expect(find.text('الإمساك'), findsOneWidget);
    expect(find.text('الإفطار'), findsOneWidget);
    expect(find.text('الفجر'), findsWidgets);
  });

  testWidgets('does not request location or notifications on screen entry',
      (tester) async {
    final store = _MemoryPrayerPreferencesStore(PrayerSettings.initial);
    final location = _CountingLocationService();
    final notifications = _CountingNotificationService();

    await tester.pumpWidget(
      _screen(
        store,
        locationService: location,
        notificationService: notifications,
      ),
    );
    await _pumpPrayerScreen(tester);

    expect(store.settings.usesDeviceLocation, isFalse);
    expect(store.settings.remindersEnabled, isFalse);
    expect(location.requests, 0);
    expect(notifications.permissionRequests, 0);
    expect(notifications.scheduleCalls, 0);
  });
}

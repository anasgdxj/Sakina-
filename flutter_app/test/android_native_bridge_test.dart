import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/bridge/android_native_bridge.dart';

const _nativeChannel = MethodChannel('com.aistudio.sakeenah/native');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, null);
  });

  test('requests city-specific prayer times from the Kotlin bridge', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'prayers': <String, dynamic>{
        'FAJR': <String, dynamic>{'minutes': 312, 'time': '05:12'},
        'SUNRISE': <String, dynamic>{'minutes': 389, 'time': '06:29'},
        'DHUHR': <String, dynamic>{'minutes': 744, 'time': '12:24'},
        'ASR': <String, dynamic>{'minutes': 966, 'time': '16:06'},
        'MAGHRIB': <String, dynamic>{'minutes': 1134, 'time': '18:54'},
        'ISHA': <String, dynamic>{'minutes': 1254, 'time': '20:54'},
        },
        'currentLocalMinutes': 744,
        'utcOffsetMinutes': 180,
      };
    });

    final schedule = await AndroidNativeBridge.calculatePrayerTimes(
      latitude: 41.0082,
      longitude: 28.9784,
      methodId: 'DIYANET',
      timeZoneId: 'Europe/Istanbul',
      usesDeviceTimeZone: false,
    );

    expect(receivedCall?.method, 'calculatePrayerTimes');
    expect(receivedCall?.arguments, {
      'latitude': 41.0082,
      'longitude': 28.9784,
      'methodId': 'DIYANET',
      'timeZoneId': 'Europe/Istanbul',
      'usesDeviceTimeZone': false,
    });
    expect(schedule.prayers['FAJR']?['time'], '05:12');
    expect(schedule.prayers['ISHA']?['minutes'], 1254);
    expect(schedule.utcOffsetMinutes, 180);
    expect(schedule.currentLocalMinutes, 744);
  });

  test('requests a one-time approximate device location through Kotlin', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'latitude': 41.0082,
        'longitude': 28.9784,
        'timeZoneId': 'Europe/Istanbul',
      };
    });

    final location = await AndroidNativeBridge.getCurrentLocation();

    expect(receivedCall?.method, 'getCurrentLocation');
    expect(location, {
      'latitude': 41.0082,
      'longitude': 28.9784,
      'timeZoneId': 'Europe/Istanbul',
    });
  });

  test('schedules prayer reminders with the selected city timezone', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return true;
    });

    final scheduled = await AndroidNativeBridge.schedulePrayerReminders(
      latitude: 51.5072,
      longitude: -0.1276,
      methodId: 'MWL',
      languageCode: 'en',
      enabled: true,
      timeZoneId: 'Europe/London',
      usesDeviceTimeZone: false,
      cityName: 'London',
    );

    expect(scheduled, isTrue);
    expect(receivedCall?.method, 'schedulePrayerReminders');
    expect(receivedCall?.arguments, {
      'latitude': 51.5072,
      'longitude': -0.1276,
      'methodId': 'MWL',
      'languageCode': 'en',
      'timeZoneId': 'Europe/London',
      'usesDeviceTimeZone': false,
      'cityName': 'London',
      'enabled': true,
    });
  });

  test('reads saved Kotlin prayer preferences for one-time migration', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'hasExplicitLocation': true,
        'cityName': 'إسطنبول',
        'latitude': 41.0082,
        'longitude': 28.9784,
        'methodId': 'DIYANET',
        'timeZoneId': 'Europe/Istanbul',
        'usesDeviceTimeZone': false,
        'notificationsEnabled': true,
      };
    });

    final settings = await AndroidNativeBridge.getPrayerPreferences();

    expect(receivedCall?.method, 'getPrayerPreferences');
    expect(settings['hasExplicitLocation'], isTrue);
    expect(settings['cityName'], 'إسطنبول');
    expect(settings['timeZoneId'], 'Europe/Istanbul');
    expect(settings['methodId'], 'DIYANET');
  });

  test('persists selected prayer settings through the native Android DataStore bridge', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return true;
    });

    final saved = await AndroidNativeBridge.savePrayerPreferences(
      cityName: 'إسطنبول',
      latitude: 41.0082,
      longitude: 28.9784,
      methodId: 'DIYANET',
      timeZoneId: 'Europe/Istanbul',
      usesDeviceTimeZone: false,
    );

    expect(saved, isTrue);
    expect(receivedCall?.method, 'savePrayerPreferences');
    expect(receivedCall?.arguments, {
      'cityName': 'إسطنبول',
      'latitude': 41.0082,
      'longitude': 28.9784,
      'methodId': 'DIYANET',
      'timeZoneId': 'Europe/Istanbul',
      'usesDeviceTimeZone': false,
    });
  });

  test('requests Hijri calendar snapshot from the Kotlin bridge', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'hijriDay': 15,
        'hijriMonthIndex': 8,
        'hijriMonthNameArabic': 'رمضان',
        'hijriYear': 1448,
        'formattedHijriArabic': '15 رمضان 1448 هـ',
        'phaseFraction': 0.5,
        'illuminationPercent': 100,
        'phaseKind': 'FULL_MOON',
        'phaseLabelArabic': 'بدر مكتمل',
        'phaseReflectionArabic': 'تأمل',
        'isWhiteDayToday': true,
        'isMondayOrThursday': false,
        'upcomingHighlights': <String>['اليوم من الأيام البيض'],
        'monthGrid': <Map<String, dynamic>>[
          {
            'hijriDay': 1,
            'dayOfWeekCalendar': 1,
            'isToday': false,
            'isWhiteDay': false,
            'isSunnahFastingDay': false,
            'specialOccasionArabic': null,
          },
          {
            'hijriDay': 15,
            'dayOfWeekCalendar': 1,
            'isToday': true,
            'isWhiteDay': true,
            'isSunnahFastingDay': false,
            'specialOccasionArabic': 'أيام بيض',
          },
        ],
      };
    });

    final snapshot = await AndroidNativeBridge.getHijriSnapshot();

    expect(receivedCall?.method, 'getHijriSnapshot');
    expect(snapshot['formattedHijriArabic'], '15 رمضان 1448 هـ');
    expect(snapshot['illuminationPercent'], 100);
    expect(snapshot['monthGrid'], hasLength(2));
  });


  test('loads floating adhkar styles and persisted settings from Android', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      calls.add(call);
      if (call.method == 'getFloatingAdhkarStyles') {
        return <Map<String, dynamic>>[
          <String, dynamic>{'id': 1, 'nameAr': 'جزيرة ديناميكية', 'category': 'الجزيرة'},
          <String, dynamic>{'id': 30, 'nameAr': 'تنبيه سفلي', 'category': 'التنبيهات'},
        ];
      }
      if (call.method == 'getFloatingAdhkarSettings') {
        return <String, dynamic>{
          'selectedStyleId': 30,
          'opacity': 0.85,
          'fontSizeSp': 17.0,
          'autoDismissSeconds': 7,
          'repeatIntervalSeconds': 45,
          'hapticEnabled': false,
        };
      }
      return null;
    });

    final styles = await AndroidNativeBridge.getFloatingAdhkarStyles();
    final settings = await AndroidNativeBridge.getFloatingAdhkarSettings();

    expect(calls.map((call) => call.method), [
      'getFloatingAdhkarStyles',
      'getFloatingAdhkarSettings',
    ]);
    expect(styles, hasLength(2));
    expect(styles.last['id'], 30);
    expect(settings['selectedStyleId'], 30);
    expect(settings['opacity'], 0.85);
    expect(settings['hapticEnabled'], isFalse);
  });

  test('saves floating adhkar style, appearance, timing and haptic settings', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'selectedStyleId': 12,
        'opacity': 0.75,
        'fontSizeSp': 18.0,
        'autoDismissSeconds': 8,
        'repeatIntervalSeconds': 60,
        'hapticEnabled': true,
      };
    });

    final saved = await AndroidNativeBridge.updateFloatingAdhkarSettings(
      selectedStyleId: 12,
      opacity: 0.75,
      fontSizeSp: 18,
      autoDismissSeconds: 8,
      repeatIntervalSeconds: 60,
      hapticEnabled: true,
    );

    expect(receivedCall?.method, 'updateFloatingAdhkarSettings');
    expect(receivedCall?.arguments, {
      'selectedStyleId': 12,
      'opacity': 0.75,
      'fontSizeSp': 18.0,
      'autoDismissSeconds': 8,
      'repeatIntervalSeconds': 60,
      'hapticEnabled': true,
    });
    expect(saved['selectedStyleId'], 12);
    expect(saved['repeatIntervalSeconds'], 60);
  });

  test('starts and stops the floating adhkar service', () async {
    final calls = <MethodCall>[];
    var running = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      calls.add(call);
      if (call.method == 'startFloatingAdhkarOverlay') {
        running = true;
        return <String, dynamic>{'status': 'started', 'running': true};
      }
      if (call.method == 'getFloatingAdhkarStatus') {
        return <String, dynamic>{'permissionGranted': true, 'running': running};
      }
      if (call.method == 'stopFloatingAdhkarOverlay') {
        running = false;
        return true;
      }
      return null;
    });

    final started = await AndroidNativeBridge.startFloatingAdhkarOverlay();
    final status = await AndroidNativeBridge.getFloatingAdhkarStatus();
    final stopped = await AndroidNativeBridge.stopFloatingAdhkarOverlay();

    expect(started['status'], 'started');
    expect(status['running'], isTrue);
    expect(stopped, isTrue);
    expect(calls.map((call) => call.method), [
      'startFloatingAdhkarOverlay',
      'getFloatingAdhkarStatus',
      'stopFloatingAdhkarOverlay',
    ]);
  });

  test('starts Quran playback with the selected reciter edition', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return null;
    });

    await AndroidNativeBridge.playQuranAudio(
      surahNumber: 2,
      ayahNumber: 255,
      audioUrl: 'https://cdn.islamic.network/quran/audio/128/ar.husary/262.mp3',
      reciterArabicName: 'محمود خليل الحصري',
      reciterId: 'ar.husary',
      repeatTarget: 3,
    );

    expect(receivedCall?.method, 'playQuranAudio');
    expect(receivedCall?.arguments, {
      'surahNumber': 2,
      'ayahNumber': 255,
      'audioUrl': 'https://cdn.islamic.network/quran/audio/128/ar.husary/262.mp3',
      'reciterArabicName': 'محمود خليل الحصري',
      'reciterId': 'ar.husary',
      'repeatTarget': 3,
    });
  });


  test('starts a complete surah audio queue through the Kotlin bridge', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return null;
    });

    await AndroidNativeBridge.playQuranSurahAudio(
      surahNumber: 1,
      ayahs: List<Map<String, int>>.generate(
        7,
        (index) => <String, int>{
          'ayahNumber': index + 1,
          'globalNumber': index + 1,
        },
      ),
      reciterArabicName: 'مشاري راشد العفاسي',
      reciterId: 'ar.alafasy',
      repeatTarget: 2,
    );

    expect(receivedCall?.method, 'playQuranSurahAudio');
    expect(receivedCall?.arguments, {
      'surahNumber': 1,
      'ayahs': List<Map<String, int>>.generate(
        7,
        (index) => <String, int>{
          'ayahNumber': index + 1,
          'globalNumber': index + 1,
        },
      ),
      'reciterArabicName': 'مشاري راشد العفاسي',
      'reciterId': 'ar.alafasy',
      'repeatTarget': 2,
    });
  });

  test('reads Quran audio download progress from Android', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'status': 'idle',
        'reciterId': 'ar.husary',
        'surahNumber': 2,
        'downloadedAyahs': 8,
        'totalAyahs': 286,
        'downloadedBytes': 20480,
        'isComplete': false,
      };
    });

    final status = await AndroidNativeBridge.getQuranAudioDownloadStatus(
      surahNumber: 2,
      reciterId: 'ar.husary',
    );

    expect(receivedCall?.method, 'getQuranAudioDownloadStatus');
    expect(receivedCall?.arguments, {'surahNumber': 2, 'reciterId': 'ar.husary'});
    expect(status['downloadedAyahs'], 8);
    expect(status['totalAyahs'], 286);
  });

  test('starts and deletes offline Quran audio through Android', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      calls.add(call);
      return true;
    });

    final started = await AndroidNativeBridge.downloadQuranSurah(
      surahNumber: 18,
      reciterId: 'ar.minshawi',
    );
    final deleted = await AndroidNativeBridge.deleteQuranSurahAudio(
      surahNumber: 18,
      reciterId: 'ar.minshawi',
    );
    final cancelled = await AndroidNativeBridge.cancelQuranSurahDownload();

    expect(started, isTrue);
    expect(deleted, isTrue);
    expect(cancelled, isTrue);
    expect(calls.map((call) => call.method), [
      'downloadQuranSurah',
      'deleteQuranSurahAudio',
      'cancelQuranSurahDownload',
    ]);
    expect(calls.first.arguments, {'surahNumber': 18, 'reciterId': 'ar.minshawi'});
  });


  test('exports backup JSON through Android document picker', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return true;
    });

    final saved = await AndroidNativeBridge.exportBackupJson('{"app":"NoorAlAbad"}');

    expect(saved, isTrue);
    expect(receivedCall?.method, 'exportBackup');
    expect(receivedCall?.arguments, {'json': '{"app":"NoorAlAbad"}'});
  });

  test('imports selected backup JSON through Android document picker', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return '{"app":"NoorAlAbad","schemaVersion":1}';
    });

    final raw = await AndroidNativeBridge.importBackupJson();

    expect(receivedCall?.method, 'importBackup');
    expect(raw, contains('NoorAlAbad'));
  });


  test('sends a milestone-aware tasbih haptic pulse to native Android', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return true;
    });

    final handled = await AndroidNativeBridge.triggerTasbihHapticPulse('MILESTONE_33');

    expect(handled, isTrue);
    expect(receivedCall?.method, 'triggerTasbihHapticPulse');
    expect(receivedCall?.arguments, {'kind': 'MILESTONE_33'});
  });

  test('checks the public Sakeenah release through the native updater', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'status': 'available',
        'versionName': '2.0.9',
        'versionCode': 33,
        'abi': 'arm64-v8a',
        'sizeBytes': 22000000,
      };
    });

    final status = await AndroidNativeBridge.checkAppUpdate();

    expect(receivedCall?.method, 'checkAppUpdate');
    expect(status['status'], 'available');
    expect(status['abi'], 'arm64-v8a');
  });

  test('downloads and verifies an ABI-specific update through Android', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'status': 'downloaded',
        'versionName': '2.0.9',
        'versionCode': 33,
        'sizeBytes': 22000000,
      };
    });

    final status = await AndroidNativeBridge.downloadAppUpdate();

    expect(receivedCall?.method, 'downloadAppUpdate');
    expect(status['status'], 'downloaded');
    expect(status['versionCode'], 33);
  });

  test('opens Android package installer only after native verification', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return 'installer_opened';
    });

    final status = await AndroidNativeBridge.installAppUpdate();

    expect(receivedCall?.method, 'installAppUpdate');
    expect(status, 'installer_opened');
  });

  test('reads the initial launcher shortcut destination', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return 'assistant';
    });

    final destination = await AndroidNativeBridge.getLaunchDestination();

    expect(receivedCall?.method, 'getLaunchDestination');
    expect(destination, 'assistant');
  });

  test('returns a broadcast stream for launcher shortcut destinations', () {
    expect(AndroidNativeBridge.observeShortcutDestinations(), isA<Stream<String>>());
  });

  test('reads and updates Quran memorization mastery from Room', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <Map<String, Object?>>[
        <String, Object?>{
          'ayahId': '1:1',
          'surahNumber': 1,
          'ayahNumber': 1,
          'masteryLevel': 'REVIEWING',
          'nextReviewAtMs': 1800000000000,
          'reviewCount': 2,
        }
      ];
    });

    final rows = await AndroidNativeBridge.updateAyahHifzMastery(
      surahNumber: 1,
      ayahNumber: 1,
      level: 'REVIEWING',
    );

    expect(receivedCall?.method, 'updateAyahHifzMastery');
    expect(receivedCall?.arguments, {
      'surahNumber': 1,
      'ayahNumber': 1,
      'level': 'REVIEWING',
    });
    expect(rows.single['masteryLevel'], 'REVIEWING');
    expect(rows.single['reviewCount'], 2);
  });

  test('loads and adds custom dhikr through the native database bridge', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <Map<String, Object?>>[
        <String, Object?>{
          'id': 'd1',
          'arabicText': 'سبحان الله',
          'sourceNote': 'Personal',
          'targetCount': 33,
          'currentCount': 0,
        }
      ];
    });

    final rows = await AndroidNativeBridge.addCustomDhikr(
      arabicText: 'سبحان الله',
      sourceNote: 'Personal',
      targetCount: 33,
    );

    expect(receivedCall?.method, 'addCustomDhikr');
    expect(receivedCall?.arguments, containsPair('targetCount', 33));
    expect(rows.single['id'], 'd1');
  });

  test('adds and removes a bookmark for a verified dhikr', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <Map<String, Object?>>[
        <String, Object?>{'id': 'b1', 'title': 'Morning', 'subtitle': '', 'referenceId': 'dhikr_1'}
      ];
    });

    final rows = await AndroidNativeBridge.addDhikrBookmark(
      referenceId: 'dhikr_1',
      title: 'Morning',
      subtitle: 'Text',
    );

    expect(receivedCall?.method, 'addDhikrBookmark');
    expect(rows.single['referenceId'], 'dhikr_1');
  });

  test('loads optional Google account status without exposing an email', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'signedIn': true,
        'displayName': 'Sakeenah User',
      };
    });

    final status = await AndroidNativeBridge.getGoogleAccountStatus();

    expect(receivedCall?.method, 'getGoogleAccountStatus');
    expect(status['signedIn'], isTrue);
    expect(status['displayName'], 'Sakeenah User');
  });

  test('starts optional Google Sign-In through the Kotlin host', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return <String, dynamic>{
        'status': 'signed_in',
        'displayName': 'Sakeenah User',
      };
    });

    final status = await AndroidNativeBridge.signInWithGoogle();

    expect(receivedCall?.method, 'signInWithGoogle');
    expect(status['status'], 'signed_in');
  });

  test('signs out from the optional Google account', () async {
    MethodCall? receivedCall;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_nativeChannel, (call) async {
      receivedCall = call;
      return true;
    });

    final signedOut = await AndroidNativeBridge.signOutGoogle();

    expect(receivedCall?.method, 'signOutGoogle');
    expect(signedOut, isTrue);
  });

}

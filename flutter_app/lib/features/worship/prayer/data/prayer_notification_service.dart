import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as timezone_data;

import 'prayer_calculation_service.dart';
import 'prayer_models.dart';

class PrayerNotificationService {
  static const int _firstNotificationId = 61000;
  static const int _daysToSchedule = 6;
  static const int _notificationSlotsPerDay = 20;
  static const String _channelId = 'sakeenah_prayer_times';
  static const String _channelName = 'تنبيهات الصلاة';

  final FlutterLocalNotificationsPlugin _plugin;
  final PrayerCalculationService _calculationService;
  bool _initialized = false;
  bool _exactAlarmsAllowed = false;

  PrayerNotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    PrayerCalculationService? calculationService,
  })  : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
        _calculationService =
            calculationService ?? PrayerCalculationService();

  Future<void> initialize() async {
    if (_initialized) return;

    timezone_data.initializeTimeZones();
    PrayerCalculationService.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('sakeenah_v4_notification');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const initializationSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (_) {},
    );
    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    await initialize();

    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return false;

      final notificationsGranted =
          await android.requestNotificationsPermission() ??
          await android.areNotificationsEnabled() ??
          false;
      if (!notificationsGranted) return false;

      var canScheduleExact =
          await android.canScheduleExactNotifications() ?? false;
      if (!canScheduleExact) {
        await android.requestExactAlarmsPermission();
        canScheduleExact =
            await android.canScheduleExactNotifications() ?? false;
      }
      _exactAlarmsAllowed = canScheduleExact;
      return true;
    }

    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
      return granted;
    }

    return false;
  }

  Future<void> syncSchedule(
    PrayerSettings settings, {
    required bool isArabic,
    DateTime? now,
  }) async {
    await initialize();
    if (!settings.remindersEnabled) {
      await cancelPrayerNotifications();
      return;
    }

    final location = _calculationService.locationFor(settings.timeZoneId);
    final localNow = tz.TZDateTime.from(now ?? DateTime.now(), location);
    await cancelPrayerNotifications();

    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      _exactAlarmsAllowed =
          await android?.canScheduleExactNotifications() ?? false;
    }

    const prayerIds = ['FAJR', 'DHUHR', 'ASR', 'MAGHRIB', 'ISHA'];
    for (var dayIndex = 0; dayIndex < _daysToSchedule; dayIndex++) {
      final requestedDay = DateTime(
        localNow.year,
        localNow.month,
        localNow.day,
      ).add(Duration(days: dayIndex));
      final schedule = await _calculationService.calculateForDate(
        settings,
        date: requestedDay,
      );

      for (var prayerIndex = 0;
          prayerIndex < schedule.prayers.length;
          prayerIndex++) {
        final prayer = schedule.prayers[prayerIndex];
        if (!prayerIds.contains(prayer.id)) continue;

        final adhanId = _notificationId(
          dayIndex,
          prayerIndex,
          isPreReminder: false,
        );
        if (prayer.time.isAfter(localNow)) {
          await _schedule(
            id: adhanId,
            title: isArabic
                ? 'حان وقت صلاة ${prayer.nameArabic}'
                : 'Time for ${prayer.nameEnglish}',
            body: isArabic
                ? 'حيّ على الصلاة، جعلها الله راحةً لقلبك.'
                : 'It is time to pray. May it bring peace to your heart.',
            time: prayer.time,
            payload: 'prayer:${prayer.id}:adhan',
          );
        }

        if (settings.reminderMinutesBefore > 0) {
          final beforeTime = prayer.time.subtract(
            Duration(minutes: settings.reminderMinutesBefore),
          );
          if (beforeTime.isAfter(localNow)) {
            await _schedule(
              id: _notificationId(
                dayIndex,
                prayerIndex,
                isPreReminder: true,
              ),
              title: isArabic
                  ? 'اقترب موعد صلاة ${prayer.nameArabic}'
                  : '${prayer.nameEnglish} is approaching',
              body: isArabic
                  ? 'بقي ${settings.reminderMinutesBefore} دقائق على الأذان.'
                  : 'The adhan is in ${settings.reminderMinutesBefore} minutes.',
              time: beforeTime,
              payload: 'prayer:${prayer.id}:before',
            );
          }
        }
      }
    }
  }

  Future<void> cancelPrayerNotifications() async {
    await initialize();
    final totalSlots = _daysToSchedule * _notificationSlotsPerDay;
    for (var offset = 0; offset < totalSlots; offset++) {
      await _plugin.cancel(_firstNotificationId + offset);
    }
  }

  int _notificationId(
    int dayIndex,
    int prayerIndex, {
    required bool isPreReminder,
  }) {
    return _firstNotificationId +
        dayIndex * _notificationSlotsPerDay +
        prayerIndex * 2 +
        (isPreReminder ? 1 : 0);
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime time,
    required String payload,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: 'مواقيت الأذان والتنبيه قبل الصلاة',
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'default',
      ),
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      time,
      details,
      androidScheduleMode: _exactAlarmsAllowed
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }
}

package com.example.notifications

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.example.FlutterHostActivity
import com.example.R
import com.example.core.astro.CalculationMethod
import com.example.core.astro.DailyPrayerSchedule
import com.example.core.astro.PrayerCalculator
import com.example.core.astro.PrayerKey
import com.example.core.i18n.AppLanguage
import com.example.data.local.LocalPreferencesDataStore
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import java.util.Calendar
import java.util.TimeZone

private const val CHANNEL_ID = "sakeenah_worship_reminders"
private const val EXTRA_TITLE = "extra_title"
private const val EXTRA_BODY = "extra_body"
private const val EXTRA_ID = "extra_id"
private const val EXTRA_IS_PRAYER = "extra_is_prayer"

class PrayerReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pendingResult = goAsync()
        CoroutineScope(Dispatchers.IO).launch {
            try {
                val appContext = context.applicationContext
                val prefs = LocalPreferencesDataStore(appContext).prefsFlow.first()
                val hasNotificationPermission = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    ContextCompat.checkSelfPermission(
                        appContext,
                        Manifest.permission.POST_NOTIFICATIONS
                    ) == PackageManager.PERMISSION_GRANTED
                } else {
                    true
                }

                val timeZone = if (prefs.guestUsesDeviceTimeZone) {
                    TimeZone.getDefault()
                } else {
                    prefs.guestTimeZoneId
                        .takeIf { it in TimeZone.getAvailableIDs() }
                        ?.let(TimeZone::getTimeZone)
                        ?: TimeZone.getDefault()
                }
                val localCalendar = Calendar.getInstance(timeZone)
                val localMinute = localCalendar.get(Calendar.HOUR_OF_DAY) * 60 +
                    localCalendar.get(Calendar.MINUTE)
                val quietConfig = QuietHoursConfig(
                    enabled = prefs.quietHoursEnabled,
                    startMinute = prefs.quietHoursStartMinute,
                    endMinute = prefs.quietHoursEndMinute,
                    allowPrayerReminders = prefs.quietHoursAllowPrayerReminders
                )
                val isPrayerReminder = intent.getBooleanExtra(EXTRA_IS_PRAYER, false)
                val isSuppressed = QuietHoursPolicy.shouldSuppressNotification(
                    localMinuteOfDay = localMinute,
                    isPrayerReminder = isPrayerReminder,
                    config = quietConfig
                )

                val reminderIsEnabled =
                    !isPrayerReminder || prefs.guestNotificationsEnabled
                if (hasNotificationPermission && reminderIsEnabled && !isSuppressed) {
                    postReminderNotification(appContext, intent)
                }

                // Recompute the next daily cycle even when quiet hours suppress this alert.
                // Quiet hours silence delivery; they never disable prayer alarm scheduling.
                reschedulePrayerAlarms(appContext)
            } catch (_: Exception) {
                // A notification or preference read failure must not crash the receiver.
                runCatching { reschedulePrayerAlarms(context.applicationContext) }
            } finally {
                pendingResult.finish()
            }
        }
    }
}

private fun postReminderNotification(context: Context, intent: Intent) {
    ensureNotificationChannel(context)
    val title = intent.getStringExtra(EXTRA_TITLE) ?: context.getString(R.string.app_name)
    val body = intent.getStringExtra(EXTRA_BODY) ?: ""
    val notifId = intent.getIntExtra(EXTRA_ID, 1001)

    val openIntent = Intent(context, FlutterHostActivity::class.java).apply {
        flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
    }
    val contentPending = PendingIntent.getActivity(
        context,
        notifId,
        openIntent,
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    val notification = NotificationCompat.Builder(context, CHANNEL_ID)
        .setSmallIcon(R.drawable.sakeenah_v4_notification)
        .setContentTitle(title)
        .setContentText(body)
        .setStyle(NotificationCompat.BigTextStyle().bigText(body))
        .setCategory(NotificationCompat.CATEGORY_REMINDER)
        .setPriority(NotificationCompat.PRIORITY_HIGH)
        .setAutoCancel(true)
        .setContentIntent(contentPending)
        .build()

    NotificationManagerCompat.from(context).notify(notifId, notification)
}

private suspend fun reschedulePrayerAlarms(context: Context) {
    val prefs = LocalPreferencesDataStore(context).prefsFlow.first()
    val hasNotifPerm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
        ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    } else {
        true
    }
    val timeZone = if (prefs.guestUsesDeviceTimeZone) {
        TimeZone.getDefault()
    } else {
        prefs.guestTimeZoneId
            .takeIf { it in TimeZone.getAvailableIDs() }
            ?.let(TimeZone::getTimeZone)
            ?: TimeZone.getDefault()
    }
    val schedule = PrayerCalculator.calculateToday(
        latitude = prefs.guestLatitude,
        longitude = prefs.guestLongitude,
        method = CalculationMethod.fromId(prefs.guestCalculationMethod),
        calendar = Calendar.getInstance(timeZone)
    )
    PrayerReminderScheduler.scheduleDailyReminders(
        context = context,
        schedule = schedule,
        language = AppLanguage.fromCode(prefs.localLanguageFallback),
        enabled = prefs.guestNotificationsEnabled && hasNotifPerm,
        timeZone = timeZone
    )
}

class BootRescheduleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val supportedActions = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_DATE_CHANGED,
            AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED
        )
        if (action !in supportedActions) return

        val pendingResult = goAsync()
        CoroutineScope(Dispatchers.IO).launch {
            try {
                reschedulePrayerAlarms(context.applicationContext)
            } finally {
                pendingResult.finish()
            }
        }
    }
}

fun ensureNotificationChannel(context: Context) {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Sakeenah Prayer & Adhkar Reminders",
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Notifications for daily prayers, Adhkar, and Friday Surah Al-Kahf reminders"
        }
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.createNotificationChannel(channel)
    }
}

object PrayerReminderScheduler {
    fun scheduleDailyReminders(
        context: Context,
        schedule: DailyPrayerSchedule,
        language: AppLanguage,
        enabled: Boolean,
        timeZone: TimeZone = TimeZone.getDefault()
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val prayers = listOf(
            PrayerKey.FAJR to schedule.fajrMinutes,
            PrayerKey.DHUHR to schedule.dhuhrMinutes,
            PrayerKey.ASR to schedule.asrMinutes,
            PrayerKey.MAGHRIB to schedule.maghribMinutes,
            PrayerKey.ISHA to schedule.ishaMinutes
        )

        ensureNotificationChannel(context)

        prayers.forEachIndexed { index, (key, minutes) ->
            val reqCode = 3000 + index
            val title = prayerReminderTitle(key, language)
            val body = prayerReminderBody(key, language)
            val intent = Intent(context, PrayerReminderReceiver::class.java).apply {
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_ID, reqCode)
                putExtra(EXTRA_IS_PRAYER, true)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                reqCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            if (!enabled) {
                alarmManager.cancel(pendingIntent)
                return@forEachIndexed
            }

            val targetCal = Calendar.getInstance(timeZone).apply {
                set(Calendar.HOUR_OF_DAY, minutes / 60)
                set(Calendar.MINUTE, minutes % 60)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= System.currentTimeMillis()) {
                    add(Calendar.DAY_OF_YEAR, 1)
                }
            }
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                targetCal.timeInMillis,
                pendingIntent
            )
        }
    }

    private fun prayerReminderTitle(key: PrayerKey, language: AppLanguage): String = when (language) {
        AppLanguage.ARABIC -> when (key) {
            PrayerKey.FAJR -> "حان وقت صلاة الفجر"
            PrayerKey.DHUHR -> "حان وقت صلاة الظهر"
            PrayerKey.ASR -> "حان وقت صلاة العصر"
            PrayerKey.MAGHRIB -> "حان وقت صلاة المغرب"
            PrayerKey.ISHA -> "حان وقت صلاة العشاء"
            PrayerKey.SUNRISE -> "الشروق"
        }
        AppLanguage.ENGLISH -> "Time for ${key.name.lowercase().replaceFirstChar { it.uppercase() }}"
        AppLanguage.TURKISH -> "${key.name.lowercase().replaceFirstChar { it.uppercase() }} vakti girdi"
    }

    private fun prayerReminderBody(key: PrayerKey, language: AppLanguage): String = when (language) {
        AppLanguage.ARABIC -> "حيّ على الصلاة — افتح سَكِينَة لأذكار الصلاة والورد اليومي"
        AppLanguage.ENGLISH -> "Open Sakeenah for post-prayer Adhkar and your daily reflection"
        AppLanguage.TURKISH -> "Namaz sonrası tesbihat ve günlük virdiniz için Sekîne'yi açın"
    }
}

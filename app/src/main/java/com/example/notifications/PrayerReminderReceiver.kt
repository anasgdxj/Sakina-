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
import com.example.MainActivity
import com.example.R
import com.example.core.astro.CalculationMethod
import com.example.core.astro.DailyPrayerSchedule
import com.example.core.astro.PrayerCalculator
import com.example.core.astro.PrayerKey
import com.example.core.i18n.AppLanguage
import java.util.Calendar

private const val CHANNEL_ID = "sakeenah_worship_reminders"
private const val PREFS_NAME = "sakeenah_prayer_reminders"
private const val PREF_ENABLED = "enabled"
private const val PREF_LANGUAGE = "language"
private const val PREF_LATITUDE = "latitude"
private const val PREF_LONGITUDE = "longitude"
private const val PREF_METHOD = "calculation_method"

private const val EXTRA_TITLE = "extra_title"
private const val EXTRA_BODY = "extra_body"
private const val EXTRA_ID = "extra_id"
private const val EXTRA_PRAYER_KEY = "extra_prayer_key"

private val REMINDER_PRAYERS = listOf(
    PrayerKey.FAJR,
    PrayerKey.DHUHR,
    PrayerKey.ASR,
    PrayerKey.MAGHRIB,
    PrayerKey.ISHA
)

private fun hasNotificationPermission(context: Context): Boolean =
    Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
        ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED

class PrayerReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prayerKey = intent.getStringExtra(EXTRA_PRAYER_KEY)
            ?.let { raw -> runCatching { PrayerKey.valueOf(raw) }.getOrNull() }

        if (!hasNotificationPermission(context)) {
            PrayerReminderScheduler.cancelAllReminders(context)
            return
        }

        // Each prayer alarm is one-shot; schedule the next occurrence before posting the alert.
        prayerKey?.let { PrayerReminderScheduler.scheduleNextOccurrence(context, it) }

        ensureNotificationChannel(context)
        val title = intent.getStringExtra(EXTRA_TITLE) ?: context.getString(R.string.app_name)
        val body = intent.getStringExtra(EXTRA_BODY) ?: ""
        val notifId = intent.getIntExtra(EXTRA_ID, 1001)

        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPending = PendingIntent.getActivity(
            context,
            notifId,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_sakinah)
            .setContentTitle(title)
            .setContentText(body)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(contentPending)
            .build()

        NotificationManagerCompat.from(context).notify(notifId, notification)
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
        latitude: Double,
        longitude: Double,
        calculationMethodId: String
    ) {
        val appContext = context.applicationContext
        val prefs = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean(PREF_ENABLED, enabled)
            .putString(PREF_LANGUAGE, language.code)
            .putString(PREF_LATITUDE, latitude.toString())
            .putString(PREF_LONGITUDE, longitude.toString())
            .putString(PREF_METHOD, calculationMethodId)
            .apply()

        ensureNotificationChannel(appContext)
        if (!enabled || !hasNotificationPermission(appContext)) {
            cancelAllReminders(appContext)
            return
        }

        REMINDER_PRAYERS.forEach { prayer ->
            scheduleNextOccurrence(appContext, prayer, language, schedule)
        }
    }

    fun restoreFromSaved(context: Context) {
        val appContext = context.applicationContext
        val prefs = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(PREF_ENABLED, false) || !hasNotificationPermission(appContext)) {
            cancelAllReminders(appContext)
            return
        }

        val latitude = prefs.getString(PREF_LATITUDE, null)?.toDoubleOrNull() ?: return
        val longitude = prefs.getString(PREF_LONGITUDE, null)?.toDoubleOrNull() ?: return
        val methodId = prefs.getString(PREF_METHOD, CalculationMethod.UMM_AL_QURA.id)
            ?: CalculationMethod.UMM_AL_QURA.id
        val method = CalculationMethod.fromId(methodId)
        val language = AppLanguage.fromCode(prefs.getString(PREF_LANGUAGE, "ar") ?: "ar")
        val today = Calendar.getInstance()
        val schedule = PrayerCalculator.calculateToday(latitude, longitude, method, today)

        scheduleDailyReminders(
            context = appContext,
            schedule = schedule,
            language = language,
            enabled = true,
            latitude = latitude,
            longitude = longitude,
            calculationMethodId = method.id
        )
    }

    fun scheduleNextOccurrence(context: Context, prayer: PrayerKey) {
        val appContext = context.applicationContext
        val prefs = appContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(PREF_ENABLED, false)) return

        val latitude = prefs.getString(PREF_LATITUDE, null)?.toDoubleOrNull() ?: return
        val longitude = prefs.getString(PREF_LONGITUDE, null)?.toDoubleOrNull() ?: return
        val method = CalculationMethod.fromId(
            prefs.getString(PREF_METHOD, CalculationMethod.UMM_AL_QURA.id)
        )
        val language = AppLanguage.fromCode(prefs.getString(PREF_LANGUAGE, "ar") ?: "ar")
        val today = Calendar.getInstance()
        val schedule = PrayerCalculator.calculateToday(latitude, longitude, method, today)
        scheduleNextOccurrence(appContext, prayer, language, schedule)
    }

    private fun scheduleNextOccurrence(
        context: Context,
        prayer: PrayerKey,
        language: AppLanguage,
        todaySchedule: DailyPrayerSchedule
    ) {
        val now = Calendar.getInstance()
        val target = now.clone() as Calendar
        var minutes = normalizedMinutes(todaySchedule.minutesFor(prayer))
        setTime(target, minutes)

        if (target.timeInMillis <= now.timeInMillis) {
            target.add(Calendar.DAY_OF_YEAR, 1)
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val latitude = prefs.getString(PREF_LATITUDE, null)?.toDoubleOrNull() ?: return
            val longitude = prefs.getString(PREF_LONGITUDE, null)?.toDoubleOrNull() ?: return
            val method = CalculationMethod.fromId(
                prefs.getString(PREF_METHOD, CalculationMethod.UMM_AL_QURA.id)
            )
            val nextDaySchedule = PrayerCalculator.calculateToday(latitude, longitude, method, target)
            minutes = normalizedMinutes(nextDaySchedule.minutesFor(prayer))
            setTime(target, minutes)
        }

        if (target.timeInMillis <= now.timeInMillis) {
            // A defensive fallback for unusual clock/time-zone transitions.
            target.add(Calendar.DAY_OF_YEAR, 1)
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val latitude = prefs.getString(PREF_LATITUDE, null)?.toDoubleOrNull() ?: return
            val longitude = prefs.getString(PREF_LONGITUDE, null)?.toDoubleOrNull() ?: return
            val method = CalculationMethod.fromId(
                prefs.getString(PREF_METHOD, CalculationMethod.UMM_AL_QURA.id)
            )
            val fallbackSchedule = PrayerCalculator.calculateToday(latitude, longitude, method, target)
            setTime(target, normalizedMinutes(fallbackSchedule.minutesFor(prayer)))
        }

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = createPrayerPendingIntent(context, prayer, language)
        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            target.timeInMillis,
            pendingIntent
        )
    }

    fun cancelAllReminders(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        REMINDER_PRAYERS.forEach { prayer ->
            val pendingIntent = createPrayerPendingIntent(context, prayer, AppLanguage.ARABIC)
            alarmManager.cancel(pendingIntent)
            pendingIntent.cancel()
        }
    }

    private fun createPrayerPendingIntent(
        context: Context,
        prayer: PrayerKey,
        language: AppLanguage
    ): PendingIntent {
        val requestCode = requestCodeFor(prayer)
        val intent = Intent(context, PrayerReminderReceiver::class.java).apply {
            putExtra(EXTRA_TITLE, prayerReminderTitle(prayer, language))
            putExtra(EXTRA_BODY, prayerReminderBody(language))
            putExtra(EXTRA_ID, requestCode)
            putExtra(EXTRA_PRAYER_KEY, prayer.name)
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun requestCodeFor(prayer: PrayerKey): Int = when (prayer) {
        PrayerKey.FAJR -> 3000
        PrayerKey.DHUHR -> 3001
        PrayerKey.ASR -> 3002
        PrayerKey.MAGHRIB -> 3003
        PrayerKey.ISHA -> 3004
        PrayerKey.SUNRISE -> 3005
    }

    private fun normalizedMinutes(minutes: Int): Int = ((minutes % 1440) + 1440) % 1440

    private fun setTime(calendar: Calendar, minutes: Int) {
        calendar.set(Calendar.HOUR_OF_DAY, minutes / 60)
        calendar.set(Calendar.MINUTE, minutes % 60)
        calendar.set(Calendar.SECOND, 0)
        calendar.set(Calendar.MILLISECOND, 0)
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

    private fun prayerReminderBody(language: AppLanguage): String = when (language) {
        AppLanguage.ARABIC -> "حيّ على الصلاة — افتح سَكِينَة لأذكار الصلاة والورد اليومي"
        AppLanguage.ENGLISH -> "Open Sakeenah for post-prayer Adhkar and your daily reflection"
        AppLanguage.TURKISH -> "Namaz sonrası tesbihat ve günlük virdiniz için Sekîne'yi açın"
    }
}

package com.example.data.local

import android.content.Context
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.floatPreferencesKey
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.audio.ReciterOption
import com.example.data.model.UserProfile
import com.example.domain.model.OverlayCustomizationSettings
import com.example.ui.theme.QuranFontChoice
import com.example.ui.theme.SakeenahDesignStyle
import com.example.ui.theme.SakeenahPalette
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.first
import com.example.core.astro.PrayerCalculator
import com.example.core.astro.CalculationMethod
import java.io.File
import org.json.JSONObject
import org.json.JSONArray
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

private val Context.sakeenahDataStore by preferencesDataStore(name = "sakeenah_ui_prefs")

data class LocalUiPrefs(
    val quranFont: QuranFontChoice = QuranFontChoice.AMIRI,
    val reciter: ReciterOption = ReciterOption.ALAFASY,
    val showTranslation: Boolean = true,
    val showTafsirInline: Boolean = false,
    val showHomeVerseCard: Boolean = true,
    val showHomeWirdCard: Boolean = true,
    val showHomeAdhkarCard: Boolean = true,
    val showHomeHabitsCard: Boolean = true,
    val fridayReminderEnabled: Boolean = true,
    val localLanguageFallback: String = "ar",
    val localThemeFallback: String = "dark",
    val colorPalette: SakeenahPalette = SakeenahPalette.SAPPHIRE_GOLD,
    val designStyle: SakeenahDesignStyle = SakeenahDesignStyle.LIQUID_GLASS,
    val guestCityName: String = "Makkah",
    val guestLatitude: Double = 21.4225,
    val guestLongitude: Double = 39.8262,
    val guestCalculationMethod: String = "UMM_AL_QURA",
    val guestTimeZoneId: String = "Asia/Riyadh",
    val guestUsesDeviceTimeZone: Boolean = false,
    val guestDailyQuranGoalPages: Long = 4L,
    val guestLastReadSurah: Long = 1L,
    val guestLastReadAyah: Long = 1L,
    val guestTasbihTotalCount: Long = 0L,
    val guestNotificationsEnabled: Boolean = false,
    val quietHoursEnabled: Boolean = false,
    val quietHoursStartMinute: Int = 22 * 60,
    val quietHoursEndMinute: Int = 7 * 60,
    val quietHoursAllowPrayerReminders: Boolean = true
) {
    fun toGuestUserProfile(): UserProfile = UserProfile(
        userId = "guest_local",
        displayName = when (localLanguageFallback) {
            "en" -> "Guest"
            "tr" -> "Misafir"
            else -> "ضيف سَكِينَة"
        },
        language = localLanguageFallback,
        themeMode = localThemeFallback,
        calculationMethod = guestCalculationMethod,
        cityName = guestCityName,
        latitude = guestLatitude,
        longitude = guestLongitude,
        dailyQuranGoalPages = guestDailyQuranGoalPages,
        lastReadSurah = guestLastReadSurah,
        lastReadAyah = guestLastReadAyah,
        tasbihTotalCount = guestTasbihTotalCount,
        notificationsEnabled = guestNotificationsEnabled
    )
}

class LocalPreferencesDataStore(private val context: Context) {
    private object Keys {
        val QURAN_FONT = stringPreferencesKey("quran_font")
        val RECITER = stringPreferencesKey("reciter")
        val SHOW_TRANSLATION = booleanPreferencesKey("show_translation")
        val SHOW_TAFSIR_INLINE = booleanPreferencesKey("show_tafsir_inline")
        val HOME_VERSE = booleanPreferencesKey("home_verse")
        val HOME_WIRD = booleanPreferencesKey("home_wird")
        val HOME_ADHKAR = booleanPreferencesKey("home_adhkar")
        val HOME_HABITS = booleanPreferencesKey("home_habits")
        val FRIDAY_REMINDER = booleanPreferencesKey("friday_reminder")
        val LOCAL_LANGUAGE = stringPreferencesKey("local_language")
        val LOCAL_THEME = stringPreferencesKey("local_theme")
        val COLOR_PALETTE = stringPreferencesKey("color_palette")
        val DESIGN_STYLE = stringPreferencesKey("design_style")
        val GUEST_CITY = stringPreferencesKey("guest_city")
        val GUEST_LAT = doublePreferencesKey("guest_lat")
        val GUEST_LNG = doublePreferencesKey("guest_lng")
        val GUEST_METHOD = stringPreferencesKey("guest_method")
        val GUEST_TIME_ZONE_ID = stringPreferencesKey("guest_timezone_id")
        val GUEST_USES_DEVICE_TIME_ZONE = booleanPreferencesKey("guest_uses_device_timezone")
        val GUEST_GOAL = longPreferencesKey("guest_goal")
        val GUEST_SURAH = longPreferencesKey("guest_surah")
        val GUEST_AYAH = longPreferencesKey("guest_ayah")
        val GUEST_TASBIH = longPreferencesKey("guest_tasbih")
        val GUEST_NOTIFS = booleanPreferencesKey("guest_notifs")
        val QUIET_HOURS_ENABLED = booleanPreferencesKey("quiet_hours_enabled")
        val QUIET_HOURS_START = intPreferencesKey("quiet_hours_start_minute")
        val QUIET_HOURS_END = intPreferencesKey("quiet_hours_end_minute")
        val QUIET_HOURS_PRAYER_EXEMPT = booleanPreferencesKey("quiet_hours_prayer_exempt")
        val LEGACY_NOOR_IMPORT_V2 = booleanPreferencesKey("legacy_noor_preferences_imported_v2")
        val OVERLAY_STYLE_ID = intPreferencesKey("overlay_style_id")
        val OVERLAY_OPACITY = floatPreferencesKey("overlay_opacity")
        val OVERLAY_FONT_SP = floatPreferencesKey("overlay_font_sp")
        val OVERLAY_DURATION_SEC = intPreferencesKey("overlay_duration_sec")
        val OVERLAY_REPEAT_INTERVAL_SEC = intPreferencesKey("overlay_repeat_interval_sec")
        val OVERLAY_HAPTIC = booleanPreferencesKey("overlay_haptic")
        val OVERLAY_REPEAT_MINUTES = intPreferencesKey("overlay_repeat_minutes")
        val OVERLAY_ANIMATION_PRESET = stringPreferencesKey("overlay_animation_preset")
        val OVERLAY_PASS_THROUGH = booleanPreferencesKey("overlay_pass_through")
        val OVERLAY_AUTO_SPEAK = booleanPreferencesKey("overlay_auto_speak")
        val OVERLAY_QUIET_ENABLED = booleanPreferencesKey("overlay_quiet_enabled")
        val OVERLAY_QUIET_START = intPreferencesKey("overlay_quiet_start_minute")
        val OVERLAY_QUIET_END = intPreferencesKey("overlay_quiet_end_minute")
        val OVERLAY_PAUSE_GAMES = booleanPreferencesKey("overlay_pause_games")
        val OVERLAY_PAUSE_VIDEO = booleanPreferencesKey("overlay_pause_video")
        val OVERLAY_PAUSE_CAMERA = booleanPreferencesKey("overlay_pause_camera")
        val FLOATING_DHIKR_DAILY_DATE = stringPreferencesKey("floating_dhikr_daily_date")
        val FLOATING_DHIKR_DAILY_COUNT = intPreferencesKey("floating_dhikr_daily_count")
        val FLOATING_DHIKR_STREAK = intPreferencesKey("floating_dhikr_streak")
    }

    val prefsFlow: Flow<LocalUiPrefs> = context.sakeenahDataStore.data.map { prefs ->
        LocalUiPrefs(
            quranFont = QuranFontChoice.entries.firstOrNull {
                it.key == prefs[Keys.QURAN_FONT]
            } ?: QuranFontChoice.AMIRI,
            reciter = ReciterOption.entries.firstOrNull {
                it.id == prefs[Keys.RECITER]
            } ?: ReciterOption.ALAFASY,
            showTranslation = prefs[Keys.SHOW_TRANSLATION] ?: true,
            showTafsirInline = prefs[Keys.SHOW_TAFSIR_INLINE] ?: false,
            showHomeVerseCard = prefs[Keys.HOME_VERSE] ?: true,
            showHomeWirdCard = prefs[Keys.HOME_WIRD] ?: true,
            showHomeAdhkarCard = prefs[Keys.HOME_ADHKAR] ?: true,
            showHomeHabitsCard = prefs[Keys.HOME_HABITS] ?: true,
            fridayReminderEnabled = prefs[Keys.FRIDAY_REMINDER] ?: true,
            localLanguageFallback = prefs[Keys.LOCAL_LANGUAGE] ?: "ar",
            localThemeFallback = prefs[Keys.LOCAL_THEME] ?: "dark",
            colorPalette = SakeenahPalette.fromId(prefs[Keys.COLOR_PALETTE]),
            designStyle = SakeenahDesignStyle.fromId(prefs[Keys.DESIGN_STYLE]),
            guestCityName = prefs[Keys.GUEST_CITY] ?: "Makkah",
            guestLatitude = prefs[Keys.GUEST_LAT] ?: 21.4225,
            guestLongitude = prefs[Keys.GUEST_LNG] ?: 39.8262,
            guestCalculationMethod = prefs[Keys.GUEST_METHOD] ?: "UMM_AL_QURA",
            guestTimeZoneId = prefs[Keys.GUEST_TIME_ZONE_ID] ?: "Asia/Riyadh",
            guestUsesDeviceTimeZone = prefs[Keys.GUEST_USES_DEVICE_TIME_ZONE] ?: false,
            guestDailyQuranGoalPages = prefs[Keys.GUEST_GOAL] ?: 4L,
            guestLastReadSurah = prefs[Keys.GUEST_SURAH] ?: 1L,
            guestLastReadAyah = prefs[Keys.GUEST_AYAH] ?: 1L,
            guestTasbihTotalCount = prefs[Keys.GUEST_TASBIH] ?: 0L,
            guestNotificationsEnabled = prefs[Keys.GUEST_NOTIFS] ?: false,
            quietHoursEnabled = prefs[Keys.QUIET_HOURS_ENABLED] ?: false,
            quietHoursStartMinute = (prefs[Keys.QUIET_HOURS_START] ?: 22 * 60).coerceIn(0, 1439),
            quietHoursEndMinute = (prefs[Keys.QUIET_HOURS_END] ?: 7 * 60).coerceIn(0, 1439),
            quietHoursAllowPrayerReminders = prefs[Keys.QUIET_HOURS_PRAYER_EXEMPT] ?: true
        )
    }

    val overlaySettingsFlow: Flow<OverlayCustomizationSettings> =
        context.sakeenahDataStore.data.map { prefs ->
            OverlayCustomizationSettings(
                selectedStyleId = (prefs[Keys.OVERLAY_STYLE_ID] ?: 1).coerceIn(1, 30),
                opacity = (prefs[Keys.OVERLAY_OPACITY] ?: 0.92f).coerceIn(0.10f, 1.0f),
                fontSizeSp = (prefs[Keys.OVERLAY_FONT_SP] ?: 15f).coerceIn(11f, 22f),
                autoDismissSeconds = (prefs[Keys.OVERLAY_DURATION_SEC] ?: 6).coerceIn(3, 15),
                repeatIntervalSeconds = (prefs[Keys.OVERLAY_REPEAT_INTERVAL_SEC] ?: 30).coerceIn(15, 120),
                repeatIntervalMinutes = (prefs[Keys.OVERLAY_REPEAT_MINUTES] ?: 15).coerceIn(5, 60),
                hapticEnabled = prefs[Keys.OVERLAY_HAPTIC] ?: true,
                animationPreset = (prefs[Keys.OVERLAY_ANIMATION_PRESET] ?: "slide")
                    .takeIf { it in setOf("fade", "slide", "bounce", "glow") } ?: "slide",
                passThroughEnabled = prefs[Keys.OVERLAY_PASS_THROUGH] ?: false,
                autoSpeak = prefs[Keys.OVERLAY_AUTO_SPEAK] ?: false,
                quietHoursEnabled = prefs[Keys.OVERLAY_QUIET_ENABLED] ?: false,
                quietHoursStartMinute = (prefs[Keys.OVERLAY_QUIET_START] ?: 23 * 60).coerceIn(0, 1439),
                quietHoursEndMinute = (prefs[Keys.OVERLAY_QUIET_END] ?: 6 * 60).coerceIn(0, 1439),
                pauseGames = prefs[Keys.OVERLAY_PAUSE_GAMES] ?: false,
                pauseVideo = prefs[Keys.OVERLAY_PAUSE_VIDEO] ?: false,
                pauseCamera = prefs[Keys.OVERLAY_PAUSE_CAMERA] ?: false,
                isOverlayActive = false
            )
        }

    suspend fun updateQuietHours(
        enabled: Boolean,
        startMinute: Int,
        endMinute: Int,
        allowPrayerReminders: Boolean
    ) {
        require(startMinute in 0..1439 && endMinute in 0..1439) {
            "Quiet-hours start and end must be valid minutes of the day."
        }
        context.sakeenahDataStore.edit { prefs ->
            prefs[Keys.QUIET_HOURS_ENABLED] = enabled
            prefs[Keys.QUIET_HOURS_START] = startMinute
            prefs[Keys.QUIET_HOURS_END] = endMinute
            prefs[Keys.QUIET_HOURS_PRAYER_EXEMPT] = allowPrayerReminders
        }
    }

    suspend fun quietHoursSettingsSnapshot(): Map<String, Any> {
        val prefs = context.sakeenahDataStore.data.first()
        return mapOf(
            "enabled" to (prefs[Keys.QUIET_HOURS_ENABLED] ?: false),
            "startMinute" to (prefs[Keys.QUIET_HOURS_START] ?: 22 * 60).coerceIn(0, 1439),
            "endMinute" to (prefs[Keys.QUIET_HOURS_END] ?: 7 * 60).coerceIn(0, 1439),
            "allowPrayerReminders" to (prefs[Keys.QUIET_HOURS_PRAYER_EXEMPT] ?: true)
        )
    }

    suspend fun updateOverlaySettings(settings: OverlayCustomizationSettings) {
        context.sakeenahDataStore.edit { prefs ->
            prefs[Keys.OVERLAY_STYLE_ID] = settings.selectedStyleId.coerceIn(1, 30)
            prefs[Keys.OVERLAY_OPACITY] = settings.opacity.coerceIn(0.10f, 1.0f)
            prefs[Keys.OVERLAY_FONT_SP] = settings.fontSizeSp.coerceIn(11f, 22f)
            prefs[Keys.OVERLAY_DURATION_SEC] = settings.autoDismissSeconds.coerceIn(3, 15)
            prefs[Keys.OVERLAY_REPEAT_INTERVAL_SEC] = settings.repeatIntervalSeconds.coerceIn(15, 120)
            prefs[Keys.OVERLAY_REPEAT_MINUTES] = settings.repeatIntervalMinutes.coerceIn(5, 60)
            prefs[Keys.OVERLAY_HAPTIC] = settings.hapticEnabled
            prefs[Keys.OVERLAY_ANIMATION_PRESET] = settings.animationPreset
                .takeIf { it in setOf("fade", "slide", "bounce", "glow") } ?: "slide"
            prefs[Keys.OVERLAY_PASS_THROUGH] = settings.passThroughEnabled
            prefs[Keys.OVERLAY_AUTO_SPEAK] = settings.autoSpeak
            prefs[Keys.OVERLAY_QUIET_ENABLED] = settings.quietHoursEnabled
            prefs[Keys.OVERLAY_QUIET_START] = settings.quietHoursStartMinute.coerceIn(0, 1439)
            prefs[Keys.OVERLAY_QUIET_END] = settings.quietHoursEndMinute.coerceIn(0, 1439)
            prefs[Keys.OVERLAY_PAUSE_GAMES] = settings.pauseGames
            prefs[Keys.OVERLAY_PAUSE_VIDEO] = settings.pauseVideo
            prefs[Keys.OVERLAY_PAUSE_CAMERA] = settings.pauseCamera
        }
    }

    suspend fun incrementFloatingAdhkarCount(): Map<String, Any> {
        val today = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
        val yesterdayCalendar = java.util.Calendar.getInstance().apply { add(java.util.Calendar.DAY_OF_YEAR, -1) }
        val yesterday = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(yesterdayCalendar.time)
        context.sakeenahDataStore.edit { prefs ->
            val previousDate = prefs[Keys.FLOATING_DHIKR_DAILY_DATE]
            val previousDaily = prefs[Keys.FLOATING_DHIKR_DAILY_COUNT] ?: 0
            val nextDaily = if (previousDate == today) previousDaily + 1 else 1
            val previousStreak = prefs[Keys.FLOATING_DHIKR_STREAK] ?: 0
            val nextStreak = when (previousDate) {
                today -> previousStreak.coerceAtLeast(1)
                yesterday -> previousStreak.coerceAtLeast(1) + 1
                else -> 1
            }
            prefs[Keys.FLOATING_DHIKR_DAILY_DATE] = today
            prefs[Keys.FLOATING_DHIKR_DAILY_COUNT] = nextDaily.coerceAtMost(1_000_000)
            prefs[Keys.FLOATING_DHIKR_STREAK] = nextStreak.coerceAtMost(100_000)
            prefs[Keys.GUEST_TASBIH] = ((prefs[Keys.GUEST_TASBIH] ?: 0L) + 1L).coerceAtMost(1_000_000_000L)
        }
        return floatingAdhkarStatsSnapshot()
    }

    suspend fun floatingAdhkarStatsSnapshot(): Map<String, Any> {
        val prefs = context.sakeenahDataStore.data.first()
        val today = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US).format(java.util.Date())
        val daily = if (prefs[Keys.FLOATING_DHIKR_DAILY_DATE] == today) {
            prefs[Keys.FLOATING_DHIKR_DAILY_COUNT] ?: 0
        } else {
            0
        }
        return mapOf(
            "dailyCount" to daily,
            "lifetimeTotal" to (prefs[Keys.GUEST_TASBIH] ?: 0L).coerceIn(0L, 1_000_000_000L),
            "streakDays" to (prefs[Keys.FLOATING_DHIKR_STREAK] ?: 0).coerceAtLeast(0),
            "dailyGoal" to 100
        )
    }

    suspend fun setQuranFont(choice: QuranFontChoice) {
        context.sakeenahDataStore.edit { it[Keys.QURAN_FONT] = choice.key }
    }

    suspend fun setReciter(reciter: ReciterOption) {
        context.sakeenahDataStore.edit { it[Keys.RECITER] = reciter.id }
    }

    suspend fun reciterPreferenceSnapshot(): Map<String, Any> {
        val stored = context.sakeenahDataStore.data.first()[Keys.RECITER]
        val reciter = ReciterOption.entries.firstOrNull { it.id == stored }
            ?: ReciterOption.ALAFASY
        return mapOf(
            "hasExplicitValue" to (stored != null),
            "reciterId" to reciter.id
        )
    }

    suspend fun saveReciterPreference(reciterId: String): String {
        val reciter = ReciterOption.entries.firstOrNull { it.id == reciterId }
            ?: throw IllegalArgumentException("Unsupported Quran reciter.")
        setReciter(reciter)
        return reciter.id
    }

    suspend fun setShowTranslation(show: Boolean) {
        context.sakeenahDataStore.edit { it[Keys.SHOW_TRANSLATION] = show }
    }

    suspend fun setShowTafsirInline(show: Boolean) {
        context.sakeenahDataStore.edit { it[Keys.SHOW_TAFSIR_INLINE] = show }
    }

    suspend fun setHomeCardVisibility(card: String, visible: Boolean) {
        context.sakeenahDataStore.edit { prefs ->
            when (card) {
                "verse" -> prefs[Keys.HOME_VERSE] = visible
                "wird" -> prefs[Keys.HOME_WIRD] = visible
                "adhkar" -> prefs[Keys.HOME_ADHKAR] = visible
                "habits" -> prefs[Keys.HOME_HABITS] = visible
            }
        }
    }

    suspend fun setFridayReminder(enabled: Boolean) {
        context.sakeenahDataStore.edit { it[Keys.FRIDAY_REMINDER] = enabled }
    }

    suspend fun setLocalLanguage(language: String) {
        context.sakeenahDataStore.edit { it[Keys.LOCAL_LANGUAGE] = language }
    }

    suspend fun setLocalLanguageAndTheme(language: String, themeMode: String) {
        context.sakeenahDataStore.edit {
            it[Keys.LOCAL_LANGUAGE] = language
            it[Keys.LOCAL_THEME] = themeMode
        }
    }

    suspend fun setColorPalette(palette: SakeenahPalette) {
        context.sakeenahDataStore.edit { it[Keys.COLOR_PALETTE] = palette.id }
    }

    suspend fun setDesignStyle(style: SakeenahDesignStyle) {
        context.sakeenahDataStore.edit { it[Keys.DESIGN_STYLE] = style.id }
    }

    /**
     * Read the persisted guest prayer configuration for one-time migration into Flutter
     * SharedPreferences. The explicit-location flag prevents default Makkah values from
     * overwriting a user's actual city when no location was ever saved.
     */
    suspend fun prayerSettingsSnapshot(): Map<String, Any> {
        val stored = context.sakeenahDataStore.data.first()
        val hasExplicitLocation =
            stored[Keys.GUEST_LAT] != null && stored[Keys.GUEST_LNG] != null
        return mapOf(
            "hasExplicitLocation" to hasExplicitLocation,
            "cityName" to (stored[Keys.GUEST_CITY] ?: "Makkah"),
            "latitude" to (stored[Keys.GUEST_LAT] ?: 21.4225),
            "longitude" to (stored[Keys.GUEST_LNG] ?: 39.8262),
            "methodId" to (stored[Keys.GUEST_METHOD] ?: "UMM_AL_QURA"),
            "timeZoneId" to (stored[Keys.GUEST_TIME_ZONE_ID] ?: "Asia/Riyadh"),
            "usesDeviceTimeZone" to (stored[Keys.GUEST_USES_DEVICE_TIME_ZONE] ?: false),
            "notificationsEnabled" to (stored[Keys.GUEST_NOTIFS] ?: false)
        )
    }

    suspend fun personalProgressSnapshot(): Map<String, Any> {
        val prefs = context.sakeenahDataStore.data.first()
        val hasReadingPosition =
            prefs[Keys.GUEST_SURAH] != null && prefs[Keys.GUEST_AYAH] != null
        return mapOf(
            "schemaVersion" to 1,
            "hasReadingPosition" to hasReadingPosition,
            "lastReadSurah" to (prefs[Keys.GUEST_SURAH] ?: 1L).coerceIn(1L, 114L),
            "lastReadAyah" to (prefs[Keys.GUEST_AYAH] ?: 1L).coerceIn(1L, 286L),
            "hasTasbihTotal" to (prefs[Keys.GUEST_TASBIH] != null),
            "tasbihTotalCount" to (prefs[Keys.GUEST_TASBIH] ?: 0L).coerceIn(0L, 1_000_000_000L),
            "hasDailyQuranGoal" to (prefs[Keys.GUEST_GOAL] != null),
            "dailyQuranGoalPages" to (prefs[Keys.GUEST_GOAL] ?: 4L).coerceIn(1L, 604L)
        )
    }

    /**
     * Merge personal progress from a local backup without overwriting progress already
     * saved on this device. Reading position and daily goal are imported only when absent;
     * the lifetime tasbih count is monotonic and therefore keeps the larger value.
     */
    suspend fun mergePersonalProgressSnapshot(snapshot: Map<*, *>): Map<String, Any> {
        val schemaVersion = (snapshot["schemaVersion"] as? Number)?.toInt()
        require(schemaVersion == 1) { "Unsupported personal progress backup schema." }

        val hasReadingPosition = snapshot["hasReadingPosition"] as? Boolean
            ?: (snapshot["lastReadSurah"] is Number && snapshot["lastReadAyah"] is Number)
        val hasTasbihTotal = snapshot["hasTasbihTotal"] as? Boolean
            ?: (snapshot["tasbihTotalCount"] is Number)
        val hasDailyQuranGoal = snapshot["hasDailyQuranGoal"] as? Boolean
            ?: (snapshot["dailyQuranGoalPages"] is Number)

        fun longValue(key: String, min: Long, max: Long): Long? {
            val raw = snapshot[key] ?: return null
            val number = raw as? Number
                ?: throw IllegalArgumentException("$key must be a number.")
            val value = number.toLong()
            require(number.toDouble() == value.toDouble() && value in min..max) {
                "$key is outside its supported range."
            }
            return value
        }

        val incomingSurah = longValue("lastReadSurah", 1L, 114L)
        val incomingAyah = longValue("lastReadAyah", 1L, 286L)
        val incomingTasbih = longValue("tasbihTotalCount", 0L, 1_000_000_000L)
        val incomingGoal = longValue("dailyQuranGoalPages", 1L, 604L)

        if (hasReadingPosition) {
            require(incomingSurah != null && incomingAyah != null) {
                "A reading position requires both surah and ayah."
            }
        }
        if (hasTasbihTotal) require(incomingTasbih != null) {
            "A tasbih total is required when the field is marked as saved."
        }
        if (hasDailyQuranGoal) require(incomingGoal != null) {
            "A Quran goal is required when the field is marked as saved."
        }

        context.sakeenahDataStore.edit { prefs ->
            if (hasReadingPosition &&
                prefs[Keys.GUEST_SURAH] == null &&
                prefs[Keys.GUEST_AYAH] == null
            ) {
                prefs[Keys.GUEST_SURAH] = incomingSurah!!
                prefs[Keys.GUEST_AYAH] = incomingAyah!!
            }
            if (hasTasbihTotal) {
                val current = prefs[Keys.GUEST_TASBIH] ?: 0L
                prefs[Keys.GUEST_TASBIH] = maxOf(current, incomingTasbih!!)
            }
            if (hasDailyQuranGoal && prefs[Keys.GUEST_GOAL] == null) {
                prefs[Keys.GUEST_GOAL] = incomingGoal!!
            }
        }
        return personalProgressSnapshot()
    }

    suspend fun updateGuestProfileFields(
        cityName: String? = null,
        latitude: Double? = null,
        longitude: Double? = null,
        calculationMethod: String? = null,
        timeZoneId: String? = null,
        usesDeviceTimeZone: Boolean? = null,
        dailyQuranGoalPages: Long? = null,
        lastReadSurah: Long? = null,
        lastReadAyah: Long? = null,
        tasbihTotalCount: Long? = null,
        notificationsEnabled: Boolean? = null
    ) {
        context.sakeenahDataStore.edit { prefs ->
            cityName?.let { prefs[Keys.GUEST_CITY] = it }
            latitude?.let { prefs[Keys.GUEST_LAT] = it }
            longitude?.let { prefs[Keys.GUEST_LNG] = it }
            calculationMethod?.let { prefs[Keys.GUEST_METHOD] = it }
            timeZoneId?.let { prefs[Keys.GUEST_TIME_ZONE_ID] = it }
            usesDeviceTimeZone?.let { prefs[Keys.GUEST_USES_DEVICE_TIME_ZONE] = it }
            dailyQuranGoalPages?.let { prefs[Keys.GUEST_GOAL] = it }
            lastReadSurah?.let { prefs[Keys.GUEST_SURAH] = it }
            lastReadAyah?.let { prefs[Keys.GUEST_AYAH] = it }
            tasbihTotalCount?.let { prefs[Keys.GUEST_TASBIH] = it }
            notificationsEnabled?.let { prefs[Keys.GUEST_NOTIFS] = it }
        }
    }

        suspend fun importFullLegacyNoorPreferences(preferencesFile: File): Result<LegacyNoorPreferenceImportResult> =
            withContext(Dispatchers.IO) {
                runCatching {
                    require(preferencesFile.isFile) { "Legacy preference archive is missing" }
                    val root = JSONObject(preferencesFile.readText(Charsets.UTF_8))
                    require(root.optString("storeName") == "noor_preferences")
                    val entries = root.optJSONArray("entries") ?: JSONArray()
                    val byKey = buildMap<String, JSONObject> {
                        for (i in 0 until entries.length()) {
                            val entry = entries.optJSONObject(i) ?: continue
                            val key = entry.optString("key").takeIf { it.isNotBlank() } ?: continue
                            put(key, entry)
                        }
                    }
                    fun stringValue(key: String): String? {
                        val entry = byKey[key] ?: return null
                        if (entry.optString("type") != "string") return null
                        return entry.optString("value").takeIf { it.isNotBlank() }
                    }
                    fun booleanValue(key: String): Boolean? {
                        val entry = byKey[key] ?: return null
                        return if (entry.optString("type") == "boolean") entry.optBoolean("value") else null
                    }
                    fun numberValue(key: String): Double? {
                        val entry = byKey[key] ?: return null
                        return when (entry.optString("type")) {
                            "int", "long", "float", "double" -> entry.optDouble("value")
                            else -> null
                        }
                    }
                    fun stringSetValue(key: String): Set<String> {
                        val entry = byKey[key] ?: return emptySet()
                        if (entry.optString("type") != "string_set") return emptySet()
                        val values = entry.optJSONArray("value") ?: return emptySet()
                        return buildSet {
                            for (i in 0 until values.length()) {
                                values.optString(i).trim().takeIf { it.isNotEmpty() }?.let(::add)
                            }
                        }
                    }
    
                    val lang = normalizeLegacyNoorLanguage(stringValue("app_language"))
                    val reciter = mapLegacyNoorReciter(stringValue("reciter_id"))
                    val savedCityId = stringValue("selected_city_id")
                    val cityId = savedCityId ?: "makkah"
                    val hasSavedCity = !savedCityId.isNullOrBlank()
                    val cityKey = cityId.lowercase().replace("_", "").replace("-", "").replace(" ", "")
                    val city = PrayerCalculator.presetCities.firstOrNull {
                        it.nameEn.lowercase().replace(" ", "") == cityKey ||
                            it.nameAr.replace(" ", "") == cityKey
                    }
                    val useGps = booleanValue("use_gps") == true
                    val lat = numberValue("gps_lat")?.takeIf { it in -90.0..90.0 }
                    val lon = numberValue("gps_lon")?.takeIf { it in -180.0..180.0 }
                    val validGps = useGps && lat != null && lon != null
                    val method = when (stringValue("calc_method")?.lowercase()) {
                        "umm_al_qura" -> CalculationMethod.UMM_AL_QURA.id
                        "mwl", "muslim_world_league" -> CalculationMethod.MWL.id
                        "egyptian", "egypt" -> CalculationMethod.EGYPT.id
                        "karachi" -> CalculationMethod.KARACHI.id
                        else -> null
                    }
                    val safeSurah = numberValue("last_surah_id")?.toInt()?.coerceIn(1, 114)
                    val safeAyah = numberValue("last_ayah_num")?.toInt()?.coerceAtLeast(1)
                    val safeTasbih = numberValue("dhikr_lifetime")?.toLong()?.coerceAtLeast(0L)
                    val snapshot = JSONObject().apply {
                        byKey.forEach { (key, value) ->
                            if (!key.startsWith("membership_")) put(key, value)
                        }
                    }.toString()
    
                    val fullImportKey = Keys.LEGACY_NOOR_IMPORT_V2
                    val snapshotKey = stringPreferencesKey("legacy_noor_preferences_snapshot_v2")
                    var alreadyImported = false
                    var importedLanguage = false
                    var importedReciter = false
                    context.sakeenahDataStore.edit { current ->
                        if (current[fullImportKey] == true) {
                            alreadyImported = true
                            return@edit
                        }
                        if (current[Keys.LOCAL_LANGUAGE] == null && lang != null) {
                            current[Keys.LOCAL_LANGUAGE] = lang
                            importedLanguage = true
                        }
                        if (current[Keys.RECITER] == null && reciter != null) {
                            current[Keys.RECITER] = reciter
                            importedReciter = true
                        }
                        if (current[Keys.GUEST_SURAH] == null && safeSurah != null) current[Keys.GUEST_SURAH] = safeSurah.toLong()
                        if (current[Keys.GUEST_AYAH] == null && safeAyah != null) current[Keys.GUEST_AYAH] = safeAyah.toLong()
                        if (current[Keys.GUEST_TASBIH] == null && safeTasbih != null) current[Keys.GUEST_TASBIH] = safeTasbih
                        if (validGps || hasSavedCity) {
                            if (current[Keys.GUEST_CITY] == null) {
                                current[Keys.GUEST_CITY] = if (validGps) "موقعي المحفوظ" else city?.nameAr ?: cityId
                            }
                            if (current[Keys.GUEST_LAT] == null) {
                                val savedLatitude = if (validGps) lat else city?.latitude
                                if (savedLatitude != null) current[Keys.GUEST_LAT] = savedLatitude
                            }
                            if (current[Keys.GUEST_LNG] == null) {
                                val savedLongitude = if (validGps) lon else city?.longitude
                                if (savedLongitude != null) current[Keys.GUEST_LNG] = savedLongitude
                            }
                        }
                        if (current[Keys.GUEST_METHOD] == null && method != null) current[Keys.GUEST_METHOD] = method
                        if (current[Keys.GUEST_USES_DEVICE_TIME_ZONE] == null && validGps) {
                            current[Keys.GUEST_USES_DEVICE_TIME_ZONE] = true
                        }
                        if (current[snapshotKey] == null) current[snapshotKey] = snapshot
                        current[fullImportKey] = true
                    }
                    LegacyNoorPreferenceImportResult(importedLanguage, importedReciter, alreadyImported)
                }
            }
}


data class LegacyNoorPreferenceImportResult(
    val importedLanguage: Boolean,
    val importedReciter: Boolean,
    val alreadyImported: Boolean
)

internal fun normalizeLegacyNoorLanguage(value: String?): String? =
    when (value?.trim()?.lowercase()) {
        "ar", "arabic" -> "ar"
        "en", "english" -> "en"
        "tr", "turkish" -> "tr"
        else -> null
    }

internal fun mapLegacyNoorReciter(value: String?): String? =
    when (value?.trim()?.lowercase()) {
        "alafasy", "ar.alafasy" -> ReciterOption.ALAFASY.id
        "husary", "ar.husary" -> ReciterOption.HUSARY.id
        "abdulbasit", "abdul_basit", "ar.abdulbasitmurattal" -> ReciterOption.ABDUL_BASIT.id
        "minshawi", "ar.minshawi" -> ReciterOption.MINSHAWI.id
        else -> null
    }

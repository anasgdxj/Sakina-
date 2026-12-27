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
    val guestNotificationsEnabled: Boolean = true,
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
        val OVERLAY_STYLE_ID = intPreferencesKey("overlay_style_id")
        val OVERLAY_OPACITY = floatPreferencesKey("overlay_opacity")
        val OVERLAY_FONT_SP = floatPreferencesKey("overlay_font_sp")
        val OVERLAY_DURATION_SEC = intPreferencesKey("overlay_duration_sec")
        val OVERLAY_REPEAT_INTERVAL_SEC = intPreferencesKey("overlay_repeat_interval_sec")
        val OVERLAY_HAPTIC = booleanPreferencesKey("overlay_haptic")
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
            guestNotificationsEnabled = prefs[Keys.GUEST_NOTIFS] ?: true,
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
                opacity = (prefs[Keys.OVERLAY_OPACITY] ?: 0.92f).coerceIn(0.45f, 1.0f),
                fontSizeSp = (prefs[Keys.OVERLAY_FONT_SP] ?: 15f).coerceIn(12f, 22f),
                autoDismissSeconds = (prefs[Keys.OVERLAY_DURATION_SEC] ?: 6).coerceIn(4, 10),
                repeatIntervalSeconds = (prefs[Keys.OVERLAY_REPEAT_INTERVAL_SEC] ?: 30).coerceIn(15, 120),
                hapticEnabled = prefs[Keys.OVERLAY_HAPTIC] ?: true,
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
            prefs[Keys.OVERLAY_OPACITY] = settings.opacity.coerceIn(0.45f, 1.0f)
            prefs[Keys.OVERLAY_FONT_SP] = settings.fontSizeSp.coerceIn(12f, 22f)
            prefs[Keys.OVERLAY_DURATION_SEC] = settings.autoDismissSeconds.coerceIn(4, 10)
            prefs[Keys.OVERLAY_REPEAT_INTERVAL_SEC] = settings.repeatIntervalSeconds.coerceIn(15, 120)
            prefs[Keys.OVERLAY_HAPTIC] = settings.hapticEnabled
        }
    }

    suspend fun setQuranFont(choice: QuranFontChoice) {
        context.sakeenahDataStore.edit { it[Keys.QURAN_FONT] = choice.key }
    }

    suspend fun setReciter(reciter: ReciterOption) {
        context.sakeenahDataStore.edit { it[Keys.RECITER] = reciter.id }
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
            "notificationsEnabled" to (stored[Keys.GUEST_NOTIFS] ?: true)
        )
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
}

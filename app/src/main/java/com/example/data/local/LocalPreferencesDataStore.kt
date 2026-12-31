package com.example.data.local

import android.content.Context
import kotlinx.coroutines.withContext
import kotlinx.coroutines.Dispatchers
import org.json.JSONObject
import java.io.File
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.audio.ReciterOption
import com.example.ui.theme.QuranFontChoice
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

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
    val guestCityName: String? = null,
    val guestLatitude: Double? = null,
    val guestLongitude: Double? = null,
    val guestCalculationMethod: String = "UMM_AL_QURA",
    val guestDailyQuranGoalPages: Long = 4L,
    val guestLastReadSurah: Long = 1L,
    val guestLastReadAyah: Long = 1L,
    val guestTasbihTotalCount: Long = 0L,
    val guestNotificationsEnabled: Boolean = true
)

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
        val GUEST_CITY_NAME = stringPreferencesKey("guest_city_name")
        val GUEST_LATITUDE = stringPreferencesKey("guest_latitude")
        val GUEST_LONGITUDE = stringPreferencesKey("guest_longitude")
        val GUEST_CALCULATION_METHOD = stringPreferencesKey("guest_calculation_method")
        val GUEST_DAILY_QURAN_GOAL_PAGES = stringPreferencesKey("guest_daily_quran_goal_pages")
        val GUEST_LAST_READ_SURAH = stringPreferencesKey("guest_last_read_surah")
        val GUEST_LAST_READ_AYAH = stringPreferencesKey("guest_last_read_ayah")
        val GUEST_TASBIH_TOTAL_COUNT = stringPreferencesKey("guest_tasbih_total_count")
        val GUEST_NOTIFICATIONS_ENABLED = booleanPreferencesKey("guest_notifications_enabled")
        val LEGACY_NOOR_IMPORTED = booleanPreferencesKey("legacy_noor_imported_v1")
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
            guestCityName = prefs[Keys.GUEST_CITY_NAME],
            guestLatitude = prefs[Keys.GUEST_LATITUDE]?.toDoubleOrNull(),
            guestLongitude = prefs[Keys.GUEST_LONGITUDE]?.toDoubleOrNull(),
            guestCalculationMethod = prefs[Keys.GUEST_CALCULATION_METHOD] ?: "UMM_AL_QURA",
            guestDailyQuranGoalPages = prefs[Keys.GUEST_DAILY_QURAN_GOAL_PAGES]?.toLongOrNull() ?: 4L,
            guestLastReadSurah = prefs[Keys.GUEST_LAST_READ_SURAH]?.toLongOrNull() ?: 1L,
            guestLastReadAyah = prefs[Keys.GUEST_LAST_READ_AYAH]?.toLongOrNull() ?: 1L,
            guestTasbihTotalCount = prefs[Keys.GUEST_TASBIH_TOTAL_COUNT]?.toLongOrNull() ?: 0L,
            guestNotificationsEnabled = prefs[Keys.GUEST_NOTIFICATIONS_ENABLED] ?: true
        )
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

    suspend fun setLocalLanguageAndTheme(language: String, themeMode: String) {
        context.sakeenahDataStore.edit {
            it[Keys.LOCAL_LANGUAGE] = language
            it[Keys.LOCAL_THEME] = themeMode
        }
    }

    suspend fun updateGuestProfileFields(
        cityName: String? = null,
        latitude: Double? = null,
        longitude: Double? = null,
        calculationMethod: String? = null,
        dailyQuranGoalPages: Long? = null,
        lastReadSurah: Long? = null,
        lastReadAyah: Long? = null,
        tasbihTotalCount: Long? = null,
        notificationsEnabled: Boolean? = null
    ) {
        context.sakeenahDataStore.edit { prefs ->
            cityName?.let { prefs[Keys.GUEST_CITY_NAME] = it }
            latitude?.takeIf { it.isFinite() && it in -90.0..90.0 }?.let {
                prefs[Keys.GUEST_LATITUDE] = it.toString()
            }
            longitude?.takeIf { it.isFinite() && it in -180.0..180.0 }?.let {
                prefs[Keys.GUEST_LONGITUDE] = it.toString()
            }
            calculationMethod?.takeIf { it.isNotBlank() }?.let {
                prefs[Keys.GUEST_CALCULATION_METHOD] = it
            }
            dailyQuranGoalPages?.coerceIn(1L, 40L)?.let {
                prefs[Keys.GUEST_DAILY_QURAN_GOAL_PAGES] = it.toString()
            }
            lastReadSurah?.coerceIn(1L, 114L)?.let {
                prefs[Keys.GUEST_LAST_READ_SURAH] = it.toString()
            }
            lastReadAyah?.coerceAtLeast(1L)?.let {
                prefs[Keys.GUEST_LAST_READ_AYAH] = it.toString()
            }
            tasbihTotalCount?.coerceAtLeast(0L)?.let {
                prefs[Keys.GUEST_TASBIH_TOTAL_COUNT] = it.toString()
            }
            notificationsEnabled?.let { prefs[Keys.GUEST_NOTIFICATIONS_ENABLED] = it }
        }
    }

    suspend fun importCompatibleLegacyPreferences(preferencesFile: File): Result<LegacyNoorPreferenceImportResult> =
        withContext(Dispatchers.IO) {
            runCatching {
                require(preferencesFile.isFile) { "Legacy preference archive is missing" }
                val root = JSONObject(preferencesFile.readText(Charsets.UTF_8))
                require(root.optString("storeName") == "noor_preferences") {
                    "Legacy preference archive has an unexpected store name"
                }

                val entries = root.optJSONArray("entries")
                    ?: throw IllegalArgumentException("Legacy preference entries are missing")
                val legacy = buildMap<String, String> {
                    for (index in 0 until entries.length()) {
                        val entry = entries.optJSONObject(index) ?: continue
                        if (entry.optString("type") != "string" || entry.isNull("value")) continue
                        val key = entry.optString("key").takeIf { it.isNotBlank() } ?: continue
                        val value = entry.optString("value").takeIf { it.isNotBlank() } ?: continue
                        put(key, value)
                    }
                }

                val legacyLanguage = normalizeLegacyNoorLanguage(legacy["app_language"])
                val legacyReciter = mapLegacyNoorReciter(legacy["reciter_id"])

                var alreadyImported = false
                var importedLanguage = false
                var importedReciter = false

                context.sakeenahDataStore.edit { current ->
                    if (current[Keys.LEGACY_NOOR_IMPORTED] == true) {
                        alreadyImported = true
                        return@edit
                    }

                    if (current[Keys.LOCAL_LANGUAGE] == null && legacyLanguage != null) {
                        current[Keys.LOCAL_LANGUAGE] = legacyLanguage
                        importedLanguage = true
                    }
                    if (current[Keys.RECITER] == null && legacyReciter != null) {
                        current[Keys.RECITER] = legacyReciter
                        importedReciter = true
                    }

                    current[Keys.LEGACY_NOOR_IMPORTED] = true
                }

                LegacyNoorPreferenceImportResult(
                    importedLanguage = importedLanguage,
                    importedReciter = importedReciter,
                    alreadyImported = alreadyImported
                )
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

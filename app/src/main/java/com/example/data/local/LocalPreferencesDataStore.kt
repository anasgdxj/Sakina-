package com.example.data.local

import android.content.Context
import kotlinx.coroutines.withContext
import kotlinx.coroutines.Dispatchers
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.doublePreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import com.example.audio.ReciterOption
import com.example.core.astro.CalculationMethod
import com.example.core.astro.PrayerCalculator
import com.example.data.model.UserProfile
import com.example.ui.theme.QuranFontChoice
import com.example.ui.theme.SakeenahDesignStyle
import com.example.ui.theme.SakeenahPalette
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
    val colorPalette: SakeenahPalette = SakeenahPalette.SAPPHIRE_GOLD,
    val designStyle: SakeenahDesignStyle = SakeenahDesignStyle.LIQUID_GLASS,
    val guestCityName: String = "Makkah",
    val guestLatitude: Double = 21.4225,
    val guestLongitude: Double = 39.8262,
    val guestCalculationMethod: String = "UMM_AL_QURA",
    val guestDailyQuranGoalPages: Long = 4L,
    val guestLastReadSurah: Long = 1L,
    val guestLastReadAyah: Long = 1L,
    val guestTasbihTotalCount: Long = 0L,
    val guestNotificationsEnabled: Boolean = true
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
        val LEGACY_NOOR_IMPORTED = booleanPreferencesKey("legacy_noor_imported_v1")
        val COLOR_PALETTE = stringPreferencesKey("color_palette")
        val DESIGN_STYLE = stringPreferencesKey("design_style")
        val GUEST_CITY = stringPreferencesKey("guest_city")
        val GUEST_LAT = doublePreferencesKey("guest_lat")
        val GUEST_LNG = doublePreferencesKey("guest_lng")
        val GUEST_METHOD = stringPreferencesKey("guest_method")
        val GUEST_GOAL = longPreferencesKey("guest_goal")
        val GUEST_SURAH = longPreferencesKey("guest_surah")
        val GUEST_AYAH = longPreferencesKey("guest_ayah")
        val GUEST_TASBIH = longPreferencesKey("guest_tasbih")
        val GUEST_NOTIFS = booleanPreferencesKey("guest_notifs")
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
            guestDailyQuranGoalPages = prefs[Keys.GUEST_GOAL] ?: 4L,
            guestLastReadSurah = prefs[Keys.GUEST_SURAH] ?: 1L,
            guestLastReadAyah = prefs[Keys.GUEST_AYAH] ?: 1L,
            guestTasbihTotalCount = prefs[Keys.GUEST_TASBIH] ?: 0L,
            guestNotificationsEnabled = prefs[Keys.GUEST_NOTIFS] ?: true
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

    suspend fun setColorPalette(palette: SakeenahPalette) {
        context.sakeenahDataStore.edit { it[Keys.COLOR_PALETTE] = palette.id }
    }

    suspend fun setDesignStyle(style: SakeenahDesignStyle) {
        context.sakeenahDataStore.edit { it[Keys.DESIGN_STYLE] = style.id }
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
            cityName?.let { prefs[Keys.GUEST_CITY] = it }
            latitude?.let { prefs[Keys.GUEST_LAT] = it }
            longitude?.let { prefs[Keys.GUEST_LNG] = it }
            calculationMethod?.let { prefs[Keys.GUEST_METHOD] = it }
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
                val cityId = stringValue("selected_city_id") ?: "makkah"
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

                val fullImportKey = booleanPreferencesKey("legacy_noor_preferences_imported_v2")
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
                    if (current[Keys.GUEST_CITY] == null) {
                        current[Keys.GUEST_CITY] = if (validGps) "موقعي المحفوظ" else city?.nameAr ?: cityId
                    }
                    if (current[Keys.GUEST_LAT] == null) current[Keys.GUEST_LAT] = if (validGps) lat!! else city?.latitude ?: 21.4225
                    if (current[Keys.GUEST_LNG] == null) current[Keys.GUEST_LNG] = if (validGps) lon!! else city?.longitude ?: 39.8262
                    if (current[Keys.GUEST_METHOD] == null && method != null) current[Keys.GUEST_METHOD] = method
                    if (current[snapshotKey] == null) current[snapshotKey] = snapshot
                    current[fullImportKey] = true
                }
                LegacyNoorPreferenceImportResult(importedLanguage, importedReciter, alreadyImported)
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

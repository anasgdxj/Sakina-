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
    val localThemeFallback: String = "dark"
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
            localThemeFallback = prefs[Keys.LOCAL_THEME] ?: "dark"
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

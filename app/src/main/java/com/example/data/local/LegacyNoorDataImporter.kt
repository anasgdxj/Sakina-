package com.example.data.local

import android.content.Context
import android.util.Log
import androidx.room.withTransaction
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest

private const val LEGACY_IMPORT_TAG = "LegacyNoorDataImport"

data class LegacyNoorDataImportReport(
    val alreadyImported: Boolean,
    val journalEntries: Int,
    val dailyWirdCompletions: Int,
    val knowledgeBookmarks: Int,
    val tafsirCacheEntries: Int,
    val bookmarkedAyahs: Int,
    val importedPreferenceEntries: Int,
    val unknownTableRowCounts: Map<String, Int>
)

object LegacyNoorDataImporter {

    suspend fun importIfNeeded(
        context: Context,
        archiveDirectory: File,
        database: SakeenahDatabase,
        preferencesStore: LocalPreferencesDataStore
    ): Result<LegacyNoorDataImportReport> = withContext(Dispatchers.IO) {
        runCatching {
            val manifestFile = File(archiveDirectory, "manifest.json")
            val databaseFile = File(archiveDirectory, "database.json")
            val preferencesFile = File(archiveDirectory, "preferences.json")
            require(manifestFile.isFile && databaseFile.isFile && preferencesFile.isFile) {
                "Legacy Noor archive is incomplete"
            }

            val manifest = JSONObject(manifestFile.readText(Charsets.UTF_8))
            require(manifest.optInt("archiveVersion") == 1) { "Unsupported legacy archive version" }
            require(manifest.optString("databaseSha256") == sha256(databaseFile)) {
                "Legacy database archive integrity check failed"
            }
            require(manifest.optString("preferencesSha256") == sha256(preferencesFile)) {
                "Legacy preferences archive integrity check failed"
            }

            val fingerprint = sha256(
                (manifest.optString("databaseSha256") + ":" + manifest.optString("preferencesSha256"))
                    .toByteArray(Charsets.UTF_8)
            )
            val preferencesRoot = JSONObject(preferencesFile.readText(Charsets.UTF_8))
            require(preferencesRoot.optString("storeName") == "noor_preferences") {
                "Legacy preferences archive has an unexpected store name"
            }
            val preferencesEntries = preferencesRoot.optJSONArray("entries") ?: JSONArray()

            val preferencesImport = preferencesStore
                .importFullLegacyNoorPreferences(preferencesFile)
                .getOrThrow()

            val dao = database.sakeenahDao()
            val existing = dao.getLegacyNoorImportMetadata(fingerprint)
            if (existing != null) {
                // Earlier releases imported Noor journal data into a preservation table.
                // Backfill the current journal table even when the archive itself is already imported.
                dao.importLocalJournalEntries(
                    dao.getImportedLegacyJournalEntries().mapNotNull(::toPersonalJournalEntry)
                )
                return@runCatching LegacyNoorDataImportReport(
                    alreadyImported = true,
                    journalEntries = existing.journalCount,
                    dailyWirdCompletions = existing.wirdCount,
                    knowledgeBookmarks = existing.knowledgeBookmarkCount,
                    tafsirCacheEntries = existing.tafsirCount,
                    bookmarkedAyahs = existing.quranBookmarkCount,
                    importedPreferenceEntries = existing.preferenceEntries,
                    unknownTableRowCounts = decodeUnknownTables(existing.unknownTablesJson)
                )
            }

            val databaseRoot = JSONObject(databaseFile.readText(Charsets.UTF_8))
            val tableRows = readTables(databaseRoot)
            val journals = tableRows["journal_entries"].orEmpty().mapNotNull(::toJournal)
            val wird = tableRows["daily_wird_completions"].orEmpty().mapNotNull(::toWird)
            val knowledge = tableRows["knowledge_bookmarks"].orEmpty().mapNotNull(::toKnowledgeBookmark)
            val tafsir = tableRows["quran_tafsir_cache"].orEmpty().mapNotNull(::toTafsir)

            val quranBookmarkKeys = readStringSet(preferencesEntries, "quran_bookmarked_ayahs")
            val quranBookmarks = quranBookmarkKeys.mapNotNull { key ->
                val parts = key.split(":")
                val surahNumber = parts.getOrNull(0)?.toIntOrNull()
                val ayahNumber = parts.getOrNull(1)?.toIntOrNull()
                if (surahNumber == null || surahNumber !in 1..114 ||
                    ayahNumber == null || ayahNumber !in 1..286
                ) {
                    null
                } else {
                    val surah = dao.getSurahByNumber(surahNumber)
                    LocalBookmarkEntity(
                        id = "legacy-noor-quran-$surahNumber-$ayahNumber",
                        itemType = "QURAN_AYAH",
                        title = surah?.nameAr ?: "سورة $surahNumber",
                        subtitle = "الآية $ayahNumber",
                        surahNumber = surahNumber,
                        ayahNumber = ayahNumber,
                        referenceId = "$surahNumber:$ayahNumber",
                        note = "مستوردة من نور الأبد",
                        createdAtMs = System.currentTimeMillis()
                    )
                }
            }

            val importedKnowledgeBookmarks = knowledge.mapNotNull { bookmark ->
                val article = dao.getKnowledgeArticleById(bookmark.entryId) ?: return@mapNotNull null
                LocalBookmarkEntity(
                    id = "legacy-noor-knowledge-${bookmark.entryId}",
                    itemType = "KNOWLEDGE_ARTICLE",
                    title = article.titleAr,
                    subtitle = article.category,
                    surahNumber = 0,
                    ayahNumber = 0,
                    referenceId = bookmark.entryId,
                    note = "مستوردة من نور الأبد",
                    createdAtMs = bookmark.savedAtMillis
                )
            }

            val personalJournalEntries = journals.mapNotNull(::toPersonalJournalEntry)

            val habitLogs = mergeWirdIntoHabitLogs(wird)
            val knownTables = setOf(
                "journal_entries",
                "daily_wird_completions",
                "knowledge_bookmarks",
                "quran_tafsir_cache"
            )
            val unknownTables = tableRows
                .filterKeys { it !in knownTables }
                .mapValues { it.value.size }
            val unknownJson = JSONObject().apply {
                unknownTables.forEach { (table, count) -> put(table, count) }
            }.toString()
            val sourceDatabaseVersion = databaseRoot.optInt("userVersion", 0)

            database.withTransaction {
                dao.importLegacyNoorJournalEntries(journals)
                dao.importLocalJournalEntries(personalJournalEntries)
                dao.importLegacyNoorWirdCompletions(wird)
                dao.importLegacyNoorKnowledgeBookmarks(knowledge)
                dao.importLegacyNoorTafsirCache(tafsir)
                dao.insertLocalBookmarks(quranBookmarks + importedKnowledgeBookmarks)
                for (legacyHabitLog in habitLogs) {
                    val existing = dao.getLocalHabitLog(legacyHabitLog.dateKey)
                    val merged = existing?.copy(
                        fajrDone = existing.fajrDone || legacyHabitLog.fajrDone,
                        dhuhrDone = existing.dhuhrDone || legacyHabitLog.dhuhrDone,
                        asrDone = existing.asrDone || legacyHabitLog.asrDone,
                        maghribDone = existing.maghribDone || legacyHabitLog.maghribDone,
                        ishaDone = existing.ishaDone || legacyHabitLog.ishaDone,
                        morningAdhkarDone = existing.morningAdhkarDone || legacyHabitLog.morningAdhkarDone,
                        eveningAdhkarDone = existing.eveningAdhkarDone || legacyHabitLog.eveningAdhkarDone,
                        quranPagesRead = maxOf(existing.quranPagesRead, legacyHabitLog.quranPagesRead),
                        tasbihCount = maxOf(existing.tasbihCount, legacyHabitLog.tasbihCount),
                        charityOrGoodDeed = existing.charityOrGoodDeed || legacyHabitLog.charityOrGoodDeed
                    ) ?: legacyHabitLog
                    dao.upsertLocalHabitLog(merged)
                }
                dao.insertLegacyNoorImportMetadata(
                    LegacyNoorImportMetadataEntity(
                        archiveFingerprint = fingerprint,
                        importedAtMs = System.currentTimeMillis(),
                        sourceDatabaseVersion = sourceDatabaseVersion,
                        preferenceEntries = preferencesEntries.length(),
                        journalCount = journals.size,
                        wirdCount = wird.size,
                        knowledgeBookmarkCount = knowledge.size,
                        tafsirCount = tafsir.size,
                        quranBookmarkCount = quranBookmarks.size,
                        unknownTablesJson = unknownJson
                    )
                )
            }

            val report = LegacyNoorDataImportReport(
                alreadyImported = false,
                journalEntries = journals.size,
                dailyWirdCompletions = wird.size,
                knowledgeBookmarks = knowledge.size,
                tafsirCacheEntries = tafsir.size,
                bookmarkedAyahs = quranBookmarks.size,
                importedPreferenceEntries = preferencesEntries.length(),
                unknownTableRowCounts = unknownTables
            )
            Log.i(
                LEGACY_IMPORT_TAG,
                "Imported Noor archive: $report; preference import alreadyImported=${preferencesImport.alreadyImported}"
            )
            report
        }.onFailure { error ->
            Log.e(
                LEGACY_IMPORT_TAG,
                "Legacy Noor import failed; the original archive and source data were left untouched",
                error
            )
        }
    }


    private fun toPersonalJournalEntry(
        legacy: LegacyNoorJournalEntryEntity
    ): LocalJournalEntryEntity? {
        val title = legacy.title.trim()
        val body = legacy.body.trim()
        val hijriDate = legacy.hijriDate.trim()
        if (title.isEmpty() || title.length > 120 ||
            body.isEmpty() || body.length > 12000 ||
            hijriDate.length > 48 || legacy.createdAtMillis <= 0L
        ) {
            return null
        }
        val mood = when (legacy.moodKey.trim().lowercase()) {
            "gratitude", "thankfulness" -> "gratitude"
            "dua", "supplication" -> "dua"
            "goal", "intention" -> "goal"
            else -> "reflection"
        }
        return LocalJournalEntryEntity(
            id = "noor-${legacy.legacyId}",
            title = title,
            body = body,
            moodKey = mood,
            hijriDate = hijriDate,
            createdAtMillis = legacy.createdAtMillis
        )
    }

    private fun readTables(root: JSONObject): Map<String, List<Map<String, Any?>>> {
        val result = linkedMapOf<String, List<Map<String, Any?>>>()
        val tables = root.optJSONArray("tables") ?: JSONArray()
        for (tableIndex in 0 until tables.length()) {
            val table = tables.optJSONObject(tableIndex) ?: continue
            val name = table.optString("name").takeIf { it.isNotBlank() } ?: continue
            val columns = table.optJSONArray("columns") ?: JSONArray()
            val rows = table.optJSONArray("rows") ?: JSONArray()
            val parsedRows = buildList {
                for (rowIndex in 0 until rows.length()) {
                    val row = rows.optJSONArray(rowIndex) ?: continue
                    val values = buildMap<String, Any?> {
                        for (columnIndex in 0 until minOf(columns.length(), row.length())) {
                            val column = columns.optString(columnIndex)
                            if (column.isNotBlank()) {
                                put(column, decodeCell(row.optJSONObject(columnIndex)))
                            }
                        }
                    }
                    add(values)
                }
            }
            result[name] = parsedRows
        }
        return result
    }

    private fun decodeCell(cell: JSONObject?): Any? {
        if (cell == null) return null
        return when (cell.optString("type")) {
            "null" -> null
            "integer" -> cell.optLong("value")
            "float" -> cell.optDouble("value")
            "string" -> cell.optString("value")
            "blob" -> cell.optString("base64")
            else -> null
        }
    }

    private fun toJournal(row: Map<String, Any?>): LegacyNoorJournalEntryEntity? {
        val id = row.long("id", -1L)
        if (id < 0L) return null
        return LegacyNoorJournalEntryEntity(
            legacyId = id,
            title = row.string("title"),
            body = row.string("body"),
            moodKey = row.string("moodKey", "CONTEMPLATION"),
            hijriDate = row.string("hijriDate"),
            createdAtMillis = row.long("createdAtMillis", 0L)
        )
    }

    private fun toWird(row: Map<String, Any?>): LegacyNoorWirdCompletionEntity? {
        val dateKey = row.string("dateKey")
        val habitId = row.string("habitId")
        if (dateKey.isBlank() || habitId.isBlank()) return null
        return LegacyNoorWirdCompletionEntity(
            dateKey = dateKey,
            habitId = habitId,
            completedAtMillis = row.long("completedAtMillis", 0L)
        )
    }

    private fun toKnowledgeBookmark(row: Map<String, Any?>): LegacyNoorKnowledgeBookmarkEntity? {
        val entryId = row.string("entryId")
        if (entryId.isBlank()) return null
        return LegacyNoorKnowledgeBookmarkEntity(
            entryId = entryId,
            savedAtMillis = row.long("savedAtMillis", 0L)
        )
    }

    private fun toTafsir(row: Map<String, Any?>): LegacyNoorTafsirCacheEntity? {
        val surahId = row.int("surahId", -1)
        val ayahNumber = row.int("ayahNumber", -1)
        if (surahId !in 1..114 || ayahNumber < 1) return null
        return LegacyNoorTafsirCacheEntity(
            surahId = surahId,
            ayahNumber = ayahNumber,
            tafsirText = row.string("tafsirText"),
            footnotes = row.string("footnotes"),
            sourceVersion = row.string("sourceVersion"),
            cachedAtMillis = row.long("cachedAtMillis", 0L)
        )
    }

    private fun mergeWirdIntoHabitLogs(items: List<LegacyNoorWirdCompletionEntity>): List<LocalHabitLogEntity> =
        items.groupBy { it.dateKey }.mapNotNull { (dateKey, rows) ->
            val ids = rows.map { it.habitId.lowercase() }
            val fajr = ids.any { "fajr" in it }
            val dhuhr = ids.any { "dhuhr" in it || "zuhr" in it }
            val asr = ids.any { "asr" in it }
            val maghrib = ids.any { "maghrib" in it }
            val isha = ids.any { "isha" in it }
            val morning = ids.any { "morning" in it || "sabah" in it }
            val evening = ids.any { "evening" in it || "masa" in it }
            val quranRead = ids.any { "quran" in it || "tilawa" in it }
            val tasbih = ids.any { "tasbih" in it || "dhikr" in it }
            val goodDeed = ids.any { "charity" in it || "sadaqa" in it || "good_deed" in it }
            if (!(fajr || dhuhr || asr || maghrib || isha || morning || evening || quranRead || tasbih || goodDeed)) {
                return@mapNotNull null
            }
            LocalHabitLogEntity(
                dateKey = dateKey,
                fajrDone = fajr,
                dhuhrDone = dhuhr,
                asrDone = asr,
                maghribDone = maghrib,
                ishaDone = isha,
                morningAdhkarDone = morning,
                eveningAdhkarDone = evening,
                quranPagesRead = if (quranRead) 1L else 0L,
                tasbihCount = if (tasbih) 1L else 0L,
                charityOrGoodDeed = goodDeed
            )
        }

    private fun readStringSet(entries: JSONArray, key: String): Set<String> {
        for (index in 0 until entries.length()) {
            val entry = entries.optJSONObject(index) ?: continue
            if (entry.optString("key") != key || entry.optString("type") != "string_set") continue
            val values = entry.optJSONArray("value") ?: return emptySet()
            return buildSet {
                for (valueIndex in 0 until values.length()) {
                    values.optString(valueIndex).trim().takeIf { it.isNotEmpty() }?.let(::add)
                }
            }
        }
        return emptySet()
    }

    private fun Map<String, Any?>.string(key: String, default: String = ""): String =
        this[key]?.toString() ?: default

    private fun Map<String, Any?>.long(key: String, default: Long): Long =
        when (val value = this[key]) {
            is Number -> value.toLong()
            is String -> value.toLongOrNull() ?: default
            else -> default
        }

    private fun Map<String, Any?>.int(key: String, default: Int): Int =
        long(key, default.toLong()).toInt()

    private fun decodeUnknownTables(raw: String): Map<String, Int> {
        val json = JSONObject(raw)
        return buildMap {
            val keys = json.keys()
            while (keys.hasNext()) {
                val key = keys.next()
                put(key, json.optInt(key))
            }
        }
    }

    private fun sha256(file: File): String = sha256(file.readBytes())

    private fun sha256(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString("") { "%02x".format(it) }
    }
}

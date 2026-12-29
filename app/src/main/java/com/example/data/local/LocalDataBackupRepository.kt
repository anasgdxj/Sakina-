package com.example.data.local

import androidx.room.withTransaction
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

/**
 * Explicit, local-only backup bridge for Room-backed user data.
 *
 * Parsing and validation finish before the database transaction starts. The
 * transaction only inserts or merges rows; it never clears a user table.
 */
class LocalDataBackupRepository(private val database: SakeenahDatabase) {
    private val dao = database.sakeenahDao()

    suspend fun exportSnapshot(): Map<String, Any> = database.withTransaction {
        mapOf(
            "schemaVersion" to SNAPSHOT_SCHEMA_VERSION,
            "bookmarks" to dao.getLocalBookmarksForBackup().map { item ->
                mapOf(
                    "id" to item.id,
                    "itemType" to item.itemType,
                    "title" to item.title,
                    "subtitle" to item.subtitle,
                    "surahNumber" to item.surahNumber,
                    "ayahNumber" to item.ayahNumber,
                    "referenceId" to item.referenceId,
                    "note" to item.note,
                    "createdAtMs" to item.createdAtMs
                )
            },
            "khatmahPlans" to dao.getLocalKhatmahPlansForBackup().map { item ->
                mapOf(
                    "id" to item.id,
                    "title" to item.title,
                    "planType" to item.planType,
                    "totalPages" to item.totalPages,
                    "completedPages" to item.completedPages,
                    "targetDays" to item.targetDays,
                    "status" to item.status,
                    "createdAtMs" to item.createdAtMs
                )
            },
            "habitLogs" to dao.getLocalHabitLogsForBackup().map { item ->
                mapOf(
                    "dateKey" to item.dateKey,
                    "fajrDone" to item.fajrDone,
                    "dhuhrDone" to item.dhuhrDone,
                    "asrDone" to item.asrDone,
                    "maghribDone" to item.maghribDone,
                    "ishaDone" to item.ishaDone,
                    "morningAdhkarDone" to item.morningAdhkarDone,
                    "eveningAdhkarDone" to item.eveningAdhkarDone,
                    "quranPagesRead" to item.quranPagesRead,
                    "tasbihCount" to item.tasbihCount,
                    "charityOrGoodDeed" to item.charityOrGoodDeed
                )
            },
            "customDhikrs" to dao.getLocalCustomDhikrsForBackup().map { item ->
                mapOf(
                    "id" to item.id,
                    "arabicText" to item.arabicText,
                    "sourceNote" to item.sourceNote,
                    "targetCount" to item.targetCount,
                    "currentCount" to item.currentCount
                )
            },
            "hifzProgress" to dao.getLocalHifzProgressForBackup().map { item ->
                mapOf(
                    "ayahId" to item.ayahId,
                    "surahNumber" to item.surahNumber,
                    "ayahNumber" to item.ayahNumber,
                    "masteryLevel" to item.masteryLevel,
                    "nextReviewAtMs" to item.nextReviewAtMs,
                    "reviewCount" to item.reviewCount
                )
            },
            "researchNotes" to dao.getLocalResearchNotesForBackup().map { item ->
                mapOf(
                    "id" to item.id,
                    "prompt" to item.prompt,
                    "answer" to item.answer,
                    "usedDeepThinking" to item.usedDeepThinking,
                    "createdAtMs" to item.createdAtMs
                )
            }
        )
    }

    suspend fun restoreSnapshot(
        snapshot: Map<*, *>,
        legacyQuranBookmarks: List<*>
    ): Map<String, Int> {
        val version = readInt(snapshot, "schemaVersion", 1, SNAPSHOT_SCHEMA_VERSION)
        require(version == SNAPSHOT_SCHEMA_VERSION) { "Unsupported local backup snapshot version." }

        // Fully parse every table before opening a write transaction.
        val incomingBookmarks = parseRecords(snapshot, "bookmarks", 3000, ::parseBookmark)
        val incomingPlans = parseRecords(snapshot, "khatmahPlans", 300, ::parseKhatmahPlan)
        val incomingHabits = parseRecords(snapshot, "habitLogs", 5000, ::parseHabitLog)
        val incomingCustomDhikrs = parseRecords(snapshot, "customDhikrs", 1000, ::parseCustomDhikr)
        val incomingHifz = parseRecords(snapshot, "hifzProgress", 7000, ::parseHifz)
        val incomingNotes = parseRecords(snapshot, "researchNotes", 500, ::parseResearchNote)

        requireUnique(incomingBookmarks.map { it.id }, "bookmark id")
        requireUnique(incomingPlans.map { it.id }, "Khatmah plan id")
        requireUnique(incomingHabits.map { it.dateKey }, "habit date")
        requireUnique(incomingCustomDhikrs.map { it.id }, "custom dhikr id")
        requireUnique(incomingHifz.map { it.ayahId }, "Hifz ayah id")
        requireUnique(incomingNotes.map { it.id }, "research note id")

        val legacyBookmarks = legacyQuranBookmarks.mapNotNull { raw ->
            val reference = raw as? String
                ?: throw IllegalArgumentException("A legacy Quran bookmark is not text.")
            val match = QURAN_BOOKMARK_PATTERN.matchEntire(reference)
                ?: throw IllegalArgumentException("A legacy Quran bookmark is malformed.")
            val surah = match.groupValues[1].toInt()
            val ayah = match.groupValues[2].toInt()
            require(surah in 1..114 && ayah in 1..286) {
                "A legacy Quran bookmark is outside the supported range."
            }
            LocalBookmarkEntity(
                id = "backup-quran-" + surah + "-" + ayah,
                itemType = "AYAH",
                title = "سورة " + surah,
                subtitle = "آية " + ayah,
                surahNumber = surah,
                ayahNumber = ayah,
                referenceId = reference,
                note = null,
                createdAtMs = System.currentTimeMillis()
            )
        }

        return database.withTransaction {
            var addedBookmarks = 0
            val knownBookmarkIds = dao.getLocalBookmarksForBackup().map { it.id }.toMutableSet()
            val knownBookmarkReferences = dao.getLocalBookmarksForBackup()
                .map { bookmarkIdentity(it.itemType, it.referenceId) }
                .toMutableSet()
            val bookmarkCandidates = incomingBookmarks + legacyBookmarks
            val bookmarksToInsert = bookmarkCandidates.filter { item ->
                val identity = bookmarkIdentity(item.itemType, item.referenceId)
                if (item.id in knownBookmarkIds || identity in knownBookmarkReferences) {
                    false
                } else {
                    knownBookmarkIds.add(item.id)
                    knownBookmarkReferences.add(identity)
                    true
                }
            }
            if (bookmarksToInsert.isNotEmpty()) {
                dao.insertBackupLocalBookmarks(bookmarksToInsert)
                addedBookmarks = bookmarksToInsert.size
            }

            val currentPlans = dao.getLocalKhatmahPlansForBackup().associateBy { it.id }
            var addedPlans = 0
            var updatedPlans = 0
            val plansToInsert = mutableListOf<LocalKhatmahPlanEntity>()
            for (incoming in incomingPlans) {
                val current = currentPlans[incoming.id]
                if (current == null) {
                    plansToInsert += incoming
                    addedPlans++
                } else {
                    val totalPages = maxOf(current.totalPages, incoming.totalPages).coerceAtLeast(1)
                    val completedPages = maxOf(current.completedPages, incoming.completedPages)
                        .coerceIn(0, totalPages)
                    val status = when {
                        completedPages >= totalPages ||
                            current.status == "COMPLETED" ||
                            incoming.status == "COMPLETED" -> "COMPLETED"
                        current.status == "PAUSED" || incoming.status == "PAUSED" -> "PAUSED"
                        else -> "ACTIVE"
                    }
                    val merged = current.copy(
                        totalPages = totalPages,
                        completedPages = completedPages,
                        status = status,
                        createdAtMs = minOf(current.createdAtMs, incoming.createdAtMs)
                    )
                    if (merged != current) {
                        dao.insertLocalKhatmahPlan(merged)
                        updatedPlans++
                    }
                }
            }
            if (plansToInsert.isNotEmpty()) dao.insertBackupLocalKhatmahPlans(plansToInsert)

            val currentHabits = dao.getLocalHabitLogsForBackup().associateBy { it.dateKey }
            var mergedHabitDays = 0
            for (incoming in incomingHabits) {
                val current = currentHabits[incoming.dateKey]
                val merged = if (current == null) incoming else current.copy(
                    fajrDone = current.fajrDone || incoming.fajrDone,
                    dhuhrDone = current.dhuhrDone || incoming.dhuhrDone,
                    asrDone = current.asrDone || incoming.asrDone,
                    maghribDone = current.maghribDone || incoming.maghribDone,
                    ishaDone = current.ishaDone || incoming.ishaDone,
                    morningAdhkarDone = current.morningAdhkarDone || incoming.morningAdhkarDone,
                    eveningAdhkarDone = current.eveningAdhkarDone || incoming.eveningAdhkarDone,
                    quranPagesRead = maxOf(current.quranPagesRead, incoming.quranPagesRead),
                    tasbihCount = maxOf(current.tasbihCount, incoming.tasbihCount),
                    charityOrGoodDeed = current.charityOrGoodDeed || incoming.charityOrGoodDeed
                )
                if (current == null || merged != current) {
                    dao.upsertLocalHabitLog(merged)
                    mergedHabitDays++
                }
            }

            val currentDhikrs = dao.getLocalCustomDhikrsForBackup().associateBy { it.id }
            var addedCustomDhikrs = 0
            var updatedCustomDhikrs = 0
            val dhikrsToInsert = mutableListOf<LocalCustomDhikrEntity>()
            for (incoming in incomingCustomDhikrs) {
                val current = currentDhikrs[incoming.id]
                if (current == null) {
                    dhikrsToInsert += incoming
                    addedCustomDhikrs++
                } else if (incoming.currentCount > current.currentCount) {
                    dao.updateLocalCustomDhikrCount(incoming.id, incoming.currentCount)
                    updatedCustomDhikrs++
                }
            }
            if (dhikrsToInsert.isNotEmpty()) dao.insertBackupLocalCustomDhikrs(dhikrsToInsert)

            val currentHifz = dao.getLocalHifzProgressForBackup().associateBy { it.ayahId }
            var addedHifzEntries = 0
            var updatedHifzEntries = 0
            for (incoming in incomingHifz) {
                val current = currentHifz[incoming.ayahId]
                if (current == null) {
                    dao.upsertHifzProgress(incoming)
                    addedHifzEntries++
                } else {
                    val merged = current.copy(
                        masteryLevel = strongerMastery(current.masteryLevel, incoming.masteryLevel),
                        nextReviewAtMs = maxOf(current.nextReviewAtMs, incoming.nextReviewAtMs),
                        reviewCount = maxOf(current.reviewCount, incoming.reviewCount)
                    )
                    if (merged != current) {
                        dao.upsertHifzProgress(merged)
                        updatedHifzEntries++
                    }
                }
            }

            val currentNoteIds = dao.getLocalResearchNotesForBackup().map { it.id }.toMutableSet()
            val notesToInsert = incomingNotes.filter { currentNoteIds.add(it.id) }
            if (notesToInsert.isNotEmpty()) dao.insertBackupLocalResearchNotes(notesToInsert)

            mapOf(
                "addedLocalBookmarks" to addedBookmarks,
                "addedKhatmahPlans" to addedPlans,
                "updatedKhatmahPlans" to updatedPlans,
                "mergedHabitDays" to mergedHabitDays,
                "addedCustomDhikrs" to addedCustomDhikrs,
                "updatedCustomDhikrs" to updatedCustomDhikrs,
                "addedHifzEntries" to addedHifzEntries,
                "updatedHifzEntries" to updatedHifzEntries,
                "addedResearchNotes" to notesToInsert.size
            )
        }
    }

    private fun parseBookmark(row: Map<*, *>): LocalBookmarkEntity {
        val id = readText(row, "id", 100, true)
        val itemType = readText(row, "itemType", 30, true).uppercase()
        val title = readText(row, "title", 150, false)
        val subtitle = readText(row, "subtitle", 200, false)
        val surah = readInt(row, "surahNumber", 0, 114)
        val ayah = readInt(row, "ayahNumber", 0, 286)
        val reference = readText(row, "referenceId", 100, true)
        val note = row["note"]?.let {
            if (it !is String || it.length > 500) throw IllegalArgumentException("A bookmark note is invalid.")
            it
        }
        val createdAt = readLong(row, "createdAtMs", 0L, MAX_TIMESTAMP)
        if (itemType == "AYAH" || itemType == "QURAN_AYAH") {
            require(surah in 1..114 && ayah in 1..286) { "A Quran bookmark is invalid." }
            require(reference == "$surah:$ayah") { "A Quran bookmark reference is inconsistent." }
        }
        return LocalBookmarkEntity(id, itemType, title, subtitle, surah, ayah, reference, note, createdAt)
    }

    private fun parseKhatmahPlan(row: Map<*, *>): LocalKhatmahPlanEntity {
        val id = readText(row, "id", 100, true)
        val title = readText(row, "title", 120, true)
        val planType = readText(row, "planType", 30, true)
        val totalPages = readInt(row, "totalPages", 1, 604)
        val completedPages = readInt(row, "completedPages", 0, totalPages)
        val targetDays = readInt(row, "targetDays", 1, 1000)
        val status = readText(row, "status", 30, true).uppercase()
        require(status in setOf("ACTIVE", "PAUSED", "COMPLETED")) { "A Khatmah status is invalid." }
        val createdAt = readLong(row, "createdAtMs", 0L, MAX_TIMESTAMP)
        return LocalKhatmahPlanEntity(id, title, planType, totalPages, completedPages, targetDays, status, createdAt)
    }

    private fun parseHabitLog(row: Map<*, *>): LocalHabitLogEntity {
        val dateKey = readText(row, "dateKey", 10, true)
        require(isValidDateKey(dateKey)) {
            "A habit date is invalid."
        }
        return LocalHabitLogEntity(
            dateKey = dateKey,
            fajrDone = readBoolean(row, "fajrDone"),
            dhuhrDone = readBoolean(row, "dhuhrDone"),
            asrDone = readBoolean(row, "asrDone"),
            maghribDone = readBoolean(row, "maghribDone"),
            ishaDone = readBoolean(row, "ishaDone"),
            morningAdhkarDone = readBoolean(row, "morningAdhkarDone"),
            eveningAdhkarDone = readBoolean(row, "eveningAdhkarDone"),
            quranPagesRead = readLong(row, "quranPagesRead", 0L, 604L),
            tasbihCount = readLong(row, "tasbihCount", 0L, 1_000_000_000L),
            charityOrGoodDeed = readBoolean(row, "charityOrGoodDeed")
        )
    }

    private fun parseCustomDhikr(row: Map<*, *>): LocalCustomDhikrEntity {
        val id = readText(row, "id", 100, true)
        val arabicText = readText(row, "arabicText", 400, true)
        val sourceNote = readText(row, "sourceNote", 200, false)
        val targetCount = readInt(row, "targetCount", 1, 10000)
        val currentCount = readLong(row, "currentCount", 0L, 1_000_000_000L)
        return LocalCustomDhikrEntity(id, arabicText, sourceNote, targetCount, currentCount)
    }

    private fun parseHifz(row: Map<*, *>): LocalHifzProgressEntity {
        val ayahId = readText(row, "ayahId", 12, true)
        val surah = readInt(row, "surahNumber", 1, 114)
        val ayah = readInt(row, "ayahNumber", 1, 286)
        require(ayahId == "$surah:$ayah") { "A Hifz ayah reference is inconsistent." }
        val mastery = readText(row, "masteryLevel", 20, true).uppercase()
        require(mastery in setOf("NEW", "REVIEWING", "MASTERED")) { "A Hifz mastery level is invalid." }
        val nextReview = readLong(row, "nextReviewAtMs", 0L, MAX_TIMESTAMP)
        val reviewCount = readInt(row, "reviewCount", 0, 1_000_000)
        return LocalHifzProgressEntity(ayahId, surah, ayah, mastery, nextReview, reviewCount)
    }

    private fun parseResearchNote(row: Map<*, *>): LocalResearchNoteEntity {
        val id = readText(row, "id", 100, true)
        val prompt = readText(row, "prompt", 300, true)
        val answer = readText(row, "answer", 8000, true)
        val usedDeepThinking = readBoolean(row, "usedDeepThinking")
        val createdAt = readLong(row, "createdAtMs", 0L, MAX_TIMESTAMP)
        return LocalResearchNoteEntity(id, prompt, answer, usedDeepThinking, createdAt)
    }

    private fun <T> parseRecords(
        snapshot: Map<*, *>,
        key: String,
        maximum: Int,
        parser: (Map<*, *>) -> T
    ): List<T> {
        val raw = snapshot[key] as? List<*>
            ?: throw IllegalArgumentException("The backup section $key is missing or invalid.")
        require(raw.size <= maximum) { "The backup section $key contains too many records." }
        return raw.map { value ->
            val row = value as? Map<*, *>
                ?: throw IllegalArgumentException("The backup section $key contains an invalid record.")
            parser(row)
        }
    }

    private fun readText(row: Map<*, *>, key: String, maximum: Int, required: Boolean): String {
        val value = row[key] as? String
            ?: throw IllegalArgumentException("Backup field $key must be text.")
        require(value.length <= maximum && (!required || value.isNotBlank())) {
            "Backup field $key is outside its allowed limits."
        }
        return value
    }

    private fun readBoolean(row: Map<*, *>, key: String): Boolean =
        row[key] as? Boolean
            ?: throw IllegalArgumentException("Backup field $key must be boolean.")

    private fun readLong(row: Map<*, *>, key: String, minimum: Long, maximum: Long): Long {
        val value = row[key] as? Number
            ?: throw IllegalArgumentException("Backup field $key must be numeric.")
        val doubleValue = value.toDouble()
        require(doubleValue.isFinite() && doubleValue % 1.0 == 0.0) {
            "Backup field $key must be a whole number."
        }
        val result = value.toLong()
        require(result in minimum..maximum) { "Backup field $key is outside its allowed range." }
        return result
    }

    private fun readInt(row: Map<*, *>, key: String, minimum: Int, maximum: Int): Int =
        readLong(row, key, minimum.toLong(), maximum.toLong()).toInt()

    private fun requireUnique(values: List<String>, label: String) {
        require(values.size == values.toSet().size) { "The backup contains duplicate $label values." }
    }

    private fun bookmarkIdentity(type: String, reference: String): String {
        val normalizedType = if (type.equals("QURAN_AYAH", true) || type.equals("AYAH", true)) {
            "AYAH"
        } else {
            type.uppercase()
        }
        return normalizedType + "|" + reference
    }

    private fun strongerMastery(first: String, second: String): String {
        fun rank(value: String): Int = when (value) {
            "MASTERED" -> 3
            "REVIEWING" -> 2
            else -> 1
        }
        return if (rank(first) >= rank(second)) first else second
    }

    private fun isValidDateKey(value: String): Boolean {
        if (!DATE_KEY_PATTERN.matches(value)) return false
        return runCatching {
            val formatter = SimpleDateFormat("yyyy-MM-dd", Locale.US).apply {
                isLenient = false
                timeZone = TimeZone.getTimeZone("UTC")
            }
            val parsed = formatter.parse(value) ?: return false
            formatter.format(parsed) == value
        }.getOrDefault(false)
    }

    companion object {
        const val SNAPSHOT_SCHEMA_VERSION = 1
        private const val MAX_TIMESTAMP = 253402300799999L
        private val DATE_KEY_PATTERN = Regex("^\\d{4}-\\d{2}-\\d{2}$")
        private val QURAN_BOOKMARK_PATTERN = Regex("^(\\d{1,3}):(\\d{1,3})$")
    }
}

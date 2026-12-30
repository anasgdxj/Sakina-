package com.example.data.local

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class LocalDataBackupRepositoryTest {
    @Test
    fun restoresEveryRoomBackedPersonalFeatureIdempotentlyAndPreservesNewerProgress() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val database = Room.inMemoryDatabaseBuilder(context, SakeenahDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        try {
            val dao = database.sakeenahDao()
            dao.insertLocalBookmark(
                LocalBookmarkEntity(
                    id = "existing-quran-bookmark",
                    itemType = "AYAH",
                    title = "سورة البقرة",
                    subtitle = "آية 255",
                    surahNumber = 2,
                    ayahNumber = 255,
                    referenceId = "2:255",
                    note = "ملاحظة موجودة",
                    createdAtMs = 10L
                )
            )
            dao.insertLocalKhatmahPlan(
                LocalKhatmahPlanEntity(
                    id = "plan-1",
                    title = "ختمتي الحالية",
                    planType = "DAILY",
                    totalPages = 604,
                    completedPages = 25,
                    targetDays = 30,
                    status = "ACTIVE",
                    createdAtMs = 10L
                )
            )
            dao.insertLocalKhatmahPlan(
                LocalKhatmahPlanEntity(
                    id = "plan-3",
                    title = "ختمة مكتملة",
                    planType = "DAILY",
                    totalPages = 604,
                    completedPages = 12,
                    targetDays = 30,
                    status = "COMPLETED",
                    createdAtMs = 10L
                )
            )
            dao.upsertLocalHabitLog(
                LocalHabitLogEntity(
                    dateKey = "2026-12-01",
                    fajrDone = false,
                    dhuhrDone = true,
                    asrDone = false,
                    maghribDone = false,
                    ishaDone = false,
                    morningAdhkarDone = true,
                    eveningAdhkarDone = false,
                    quranPagesRead = 8L,
                    tasbihCount = 12L,
                    charityOrGoodDeed = false
                )
            )
            dao.insertLocalCustomDhikr(
                LocalCustomDhikrEntity(
                    id = "custom-1",
                    arabicText = "سبحان الله",
                    sourceNote = "ذكر شخصي",
                    targetCount = 33,
                    currentCount = 14L
                )
            )
            dao.upsertHifzProgress(
                LocalHifzProgressEntity(
                    ayahId = "5:1",
                    surahNumber = 5,
                    ayahNumber = 1,
                    masteryLevel = "MASTERED",
                    nextReviewAtMs = 3000L,
                    reviewCount = 3
                )
            )
            dao.insertResearchNote(
                LocalResearchNoteEntity(
                    id = "note-1",
                    prompt = "سؤال محفوظ",
                    answer = "إجابة محفوظة",
                    usedDeepThinking = false,
                    createdAtMs = 10L
                )
            )

            val snapshot = snapshot(
                bookmarks = listOf(
                    bookmark("backup-quran", "QURAN_AYAH", "2:255", 2, 255),
                    bookmark("backup-dhikr", "DHIKR", "morning:1", 0, 0)
                ),
                plans = listOf(
                    plan("plan-1", "نسخة أقدم", 40, status = "PAUSED"),
                    plan("plan-2", "ختمة جديدة", 0),
                    plan("plan-3", "نسخة نشطة أقدم", 9, status = "ACTIVE")
                ),
                habits = listOf(
                    habit("2026-12-01", fajr = true, pages = 5, tasbih = 9),
                    habit("2026-12-02", pages = 3, tasbih = 2)
                ),
                customDhikrs = listOf(
                    customDhikr("custom-1", "نص قديم", 5),
                    customDhikr("custom-2", "الحمد لله", 12)
                ),
                hifz = listOf(
                    hifz("5:1", 5, 1, "REVIEWING", 5000, 9),
                    hifz("5:2", 5, 2, "NEW", 6000, 0)
                ),
                notes = listOf(
                    researchNote("note-1", "نسخة أقدم"),
                    researchNote("note-2", "ملاحظة جديدة")
                )
            )

            val repository = LocalDataBackupRepository(database)
            val first = repository.restoreSnapshot(snapshot, listOf("2:255", "18:10"))

            assertEquals(2, first["addedLocalBookmarks"])
            assertEquals(1, first["addedKhatmahPlans"])
            assertEquals(1, first["updatedKhatmahPlans"])
            assertEquals(2, first["mergedHabitDays"])
            assertEquals(1, first["addedCustomDhikrs"])
            assertEquals(0, first["updatedCustomDhikrs"])
            assertEquals(1, first["addedHifzEntries"])
            assertEquals(1, first["updatedHifzEntries"])
            assertEquals(1, first["addedResearchNotes"])

            val bookmarks = dao.getLocalBookmarksForBackup()
            assertEquals(3, bookmarks.size)
            assertTrue(bookmarks.any { it.itemType == "DHIKR" && it.referenceId == "morning:1" })
            assertTrue(bookmarks.any { it.itemType == "AYAH" && it.referenceId == "18:10" })
            assertEquals("ملاحظة موجودة", bookmarks.first { it.id == "existing-quran-bookmark" }.note)

            val plans = dao.getLocalKhatmahPlansForBackup().associateBy { it.id }
            assertEquals(40, plans["plan-1"]?.completedPages)
            assertEquals("ختمتي الحالية", plans["plan-1"]?.title)
            assertEquals("PAUSED", plans["plan-1"]?.status)
            assertEquals("COMPLETED", plans["plan-3"]?.status)
            assertEquals(12, plans["plan-3"]?.completedPages)
            assertTrue(plans.containsKey("plan-2"))

            val habits = dao.getLocalHabitLogsForBackup().associateBy { it.dateKey }
            assertTrue(habits["2026-12-01"]!!.fajrDone)
            assertTrue(habits["2026-12-01"]!!.dhuhrDone)
            assertEquals(8L, habits["2026-12-01"]!!.quranPagesRead)
            assertEquals(12L, habits["2026-12-01"]!!.tasbihCount)
            assertTrue(habits.containsKey("2026-12-02"))

            val dhikrs = dao.getLocalCustomDhikrsForBackup().associateBy { it.id }
            assertEquals(14L, dhikrs["custom-1"]?.currentCount)
            assertEquals("سبحان الله", dhikrs["custom-1"]?.arabicText)
            assertTrue(dhikrs.containsKey("custom-2"))

            val hifz = dao.getLocalHifzProgressForBackup().associateBy { it.ayahId }
            assertEquals("MASTERED", hifz["5:1"]?.masteryLevel)
            assertEquals(9, hifz["5:1"]?.reviewCount)
            assertEquals(5000L, hifz["5:1"]?.nextReviewAtMs)
            assertTrue(hifz.containsKey("5:2"))

            val notes = dao.getLocalResearchNotesForBackup().associateBy { it.id }
            assertEquals("سؤال محفوظ", notes["note-1"]?.prompt)
            assertTrue(notes.containsKey("note-2"))

            val second = repository.restoreSnapshot(snapshot, listOf("2:255", "18:10"))
            assertEquals(0, second["addedLocalBookmarks"])
            assertEquals(0, second["addedKhatmahPlans"])
            assertEquals(0, second["updatedKhatmahPlans"])
            assertEquals(0, second["mergedHabitDays"])
            assertEquals(0, second["addedCustomDhikrs"])
            assertEquals(0, second["updatedCustomDhikrs"])
            assertEquals(0, second["addedHifzEntries"])
            assertEquals(0, second["updatedHifzEntries"])
            assertEquals(0, second["addedResearchNotes"])
        } finally {
            database.close()
        }
    }

    @Test
    fun validatesTheWholeSnapshotBeforeWritingAnyRoomRows() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val database = Room.inMemoryDatabaseBuilder(context, SakeenahDatabase::class.java)
            .allowMainThreadQueries()
            .build()

        try {
            val dao = database.sakeenahDao()
            dao.insertLocalCustomDhikr(
                LocalCustomDhikrEntity("existing", "استغفر الله", "شخصي", 33, 2L)
            )
            val malformed = snapshot(
                customDhikrs = listOf(customDhikr("new", "ذكر جديد", 8)),
                hifz = listOf(hifz("5:1", 6, 1, "NEW", 100, 0))
            )

            val error = runCatching {
                LocalDataBackupRepository(database).restoreSnapshot(malformed, emptyList<Any>())
            }.exceptionOrNull()

            assertTrue(error is IllegalArgumentException)
            val records = dao.getLocalCustomDhikrsForBackup()
            assertEquals(1, records.size)
            assertFalse(records.any { it.id == "new" })
        } finally {
            database.close()
        }
    }

    @Test
    fun exportsAllPersonalRoomTablesAsAStableVersionedSnapshot() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val database = Room.inMemoryDatabaseBuilder(context, SakeenahDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        try {
            val snapshot = LocalDataBackupRepository(database).exportSnapshot()
            assertEquals(1, snapshot["schemaVersion"])
            assertTrue(snapshot["bookmarks"] is List<*>)
            assertTrue(snapshot["khatmahPlans"] is List<*>)
            assertTrue(snapshot["habitLogs"] is List<*>)
            assertTrue(snapshot["customDhikrs"] is List<*>)
            assertTrue(snapshot["hifzProgress"] is List<*>)
            assertTrue(snapshot["researchNotes"] is List<*>)
        } finally {
            database.close()
        }
    }

    private fun snapshot(
        bookmarks: List<Map<String, Any?>> = emptyList(),
        plans: List<Map<String, Any?>> = emptyList(),
        habits: List<Map<String, Any?>> = emptyList(),
        customDhikrs: List<Map<String, Any?>> = emptyList(),
        hifz: List<Map<String, Any?>> = emptyList(),
        notes: List<Map<String, Any?>> = emptyList()
    ): Map<String, Any> = mapOf(
        "schemaVersion" to 1,
        "bookmarks" to bookmarks,
        "khatmahPlans" to plans,
        "habitLogs" to habits,
        "customDhikrs" to customDhikrs,
        "hifzProgress" to hifz,
        "researchNotes" to notes
    )

    private fun bookmark(
        id: String,
        type: String,
        reference: String,
        surah: Int,
        ayah: Int
    ): Map<String, Any?> = mapOf(
        "id" to id,
        "itemType" to type,
        "title" to "عنوان",
        "subtitle" to "تفصيل",
        "surahNumber" to surah,
        "ayahNumber" to ayah,
        "referenceId" to reference,
        "note" to null,
        "createdAtMs" to 20L
    )

    private fun plan(
        id: String,
        title: String,
        completedPages: Int,
        status: String = "ACTIVE"
    ): Map<String, Any?> = mapOf(
        "id" to id,
        "title" to title,
        "planType" to "DAILY",
        "totalPages" to 604,
        "completedPages" to completedPages,
        "targetDays" to 30,
        "status" to status,
        "createdAtMs" to 20L
    )

    private fun habit(
        date: String,
        fajr: Boolean = false,
        pages: Long,
        tasbih: Long
    ): Map<String, Any?> = mapOf(
        "dateKey" to date,
        "fajrDone" to fajr,
        "dhuhrDone" to false,
        "asrDone" to false,
        "maghribDone" to false,
        "ishaDone" to false,
        "morningAdhkarDone" to false,
        "eveningAdhkarDone" to false,
        "quranPagesRead" to pages,
        "tasbihCount" to tasbih,
        "charityOrGoodDeed" to false
    )

    private fun customDhikr(id: String, text: String, count: Long): Map<String, Any?> = mapOf(
        "id" to id,
        "arabicText" to text,
        "sourceNote" to "ذكر شخصي",
        "targetCount" to 33,
        "currentCount" to count
    )

    private fun hifz(
        id: String,
        surah: Int,
        ayah: Int,
        mastery: String,
        nextReview: Long,
        reviewCount: Int
    ): Map<String, Any?> = mapOf(
        "ayahId" to id,
        "surahNumber" to surah,
        "ayahNumber" to ayah,
        "masteryLevel" to mastery,
        "nextReviewAtMs" to nextReview,
        "reviewCount" to reviewCount
    )

    private fun researchNote(id: String, prompt: String): Map<String, Any?> = mapOf(
        "id" to id,
        "prompt" to prompt,
        "answer" to "إجابة محفوظة",
        "usedDeepThinking" to false,
        "createdAtMs" to 20L
    )
}

package com.example.data.local

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class LegacyNoorDataImporterTest {
    @Test
    fun importsNoorHistoryIdempotentlyAndMergesRatherThanReplacingCurrentProgress() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val database = Room.inMemoryDatabaseBuilder(context, SakeenahDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        val archiveDirectory = File(context.cacheDir, "noor-import-fixture-${System.nanoTime()}")
        assertTrue(archiveDirectory.mkdirs())

        try {
            val dateKey = "2026-04-04"
            val dao = database.sakeenahDao()
            dao.upsertLocalHabitLog(
                LocalHabitLogEntity(
                    dateKey = dateKey,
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

            val databaseSnapshot = JSONObject()
                .put("userVersion", 2)
                .put(
                    "tables",
                    JSONArray().put(
                        table(
                            "journal_entries",
                            listOf("id", "title", "body", "moodKey", "hijriDate", "createdAtMillis"),
                            listOf(
                                listOf(
                                    integer(17),
                                    string("يوميات"),
                                    string("ملاحظة شخصية"),
                                    string("CONTEMPLATION"),
                                    string(""),
                                    integer(1712188800000L)
                                )
                            )
                        )
                    ).put(
                        table(
                            "daily_wird_completions",
                            listOf("dateKey", "habitId", "completedAtMillis"),
                            listOf(
                                listOf(string(dateKey), string("fajr"), integer(1712188800000L)),
                                listOf(string(dateKey), string("asr"), integer(1712188800001L)),
                                listOf(string(dateKey), string("quran_read"), integer(1712188800002L)),
                                listOf(string(dateKey), string("tasbih"), integer(1712188800003L)),
                                listOf(string(dateKey), string("charity"), integer(1712188800004L))
                            )
                        )
                    )
                )
            val preferencesSnapshot = JSONObject()
                .put("storeName", "noor_preferences")
                .put("entries", JSONArray())

            val databaseFile = File(archiveDirectory, "database.json")
            val preferencesFile = File(archiveDirectory, "preferences.json")
            databaseFile.writeText(databaseSnapshot.toString(), Charsets.UTF_8)
            preferencesFile.writeText(preferencesSnapshot.toString(), Charsets.UTF_8)
            val manifest = JSONObject()
                .put("archiveVersion", 1)
                .put("sourceDatabase", "noor_al_abad.db")
                .put("sourceDatabaseVersion", 2)
                .put("databaseTables", 2)
                .put("databaseRows", 6)
                .put("preferenceEntries", 0)
                .put("databaseSha256", sha256(databaseFile))
                .put("preferencesSha256", sha256(preferencesFile))
                .put("createdAtMillis", System.currentTimeMillis())
            File(archiveDirectory, "manifest.json").writeText(manifest.toString(), Charsets.UTF_8)

            val store = LocalPreferencesDataStore(context)
            val first = LegacyNoorDataImporter.importIfNeeded(
                context = context,
                archiveDirectory = archiveDirectory,
                database = database,
                preferencesStore = store
            ).getOrThrow()

            assertFalse(first.alreadyImported)
            assertEquals(5, first.dailyWirdCompletions)
            assertEquals(1, first.journalEntries)

            val merged = dao.observeLocalHabitLogs().first().single()
            assertTrue(merged.fajrDone)
            assertTrue(merged.dhuhrDone)
            assertTrue(merged.asrDone)
            assertTrue(merged.morningAdhkarDone)
            assertEquals(8L, merged.quranPagesRead)
            assertEquals(12L, merged.tasbihCount)
            assertTrue(merged.charityOrGoodDeed)

            val importedJournal = dao.observeImportedLegacyJournalEntries().first()
            assertEquals(1, importedJournal.size)
            assertEquals("ملاحظة شخصية", importedJournal.single().body)

            val visibleJournal = dao.getLocalJournalEntries()
            assertEquals(1, visibleJournal.size)
            assertEquals("noor-17", visibleJournal.single().id)
            assertEquals("reflection", visibleJournal.single().moodKey)
            assertEquals("ملاحظة شخصية", visibleJournal.single().body)

            dao.deleteLocalJournalEntry("noor-17")
            assertTrue(dao.getLocalJournalEntries().isEmpty())

            val repeated = LegacyNoorDataImporter.importIfNeeded(
                context = context,
                archiveDirectory = archiveDirectory,
                database = database,
                preferencesStore = store
            ).getOrThrow()
            assertTrue(repeated.alreadyImported)
            assertEquals(1, dao.observeLocalHabitLogs().first().size)
            assertEquals(1, dao.observeImportedLegacyJournalEntries().first().size)
            assertEquals("noor-17", dao.getLocalJournalEntries().single().id)
        } finally {
            database.close()
            archiveDirectory.deleteRecursively()
        }
    }

    private fun table(
        name: String,
        columns: List<String>,
        rows: List<List<JSONObject>>
    ): JSONObject = JSONObject()
        .put("name", name)
        .put("columns", JSONArray(columns))
        .put(
            "rows",
            JSONArray().apply {
                rows.forEach { row -> put(JSONArray(row)) }
            }
        )

    private fun string(value: String): JSONObject =
        JSONObject().put("type", "string").put("value", value)

    private fun integer(value: Long): JSONObject =
        JSONObject().put("type", "integer").put("value", value)

    private fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input ->
            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
            while (true) {
                val count = input.read(buffer)
                if (count < 0) break
                digest.update(buffer, 0, count)
            }
        }
        return digest.digest().joinToString("") { byte -> "%02x".format(byte) }
    }
}

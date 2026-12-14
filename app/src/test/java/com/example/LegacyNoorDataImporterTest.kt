package com.example

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.example.data.local.LegacyNoorArchive
import com.example.data.local.LegacyNoorDataImporter
import com.example.data.local.LocalPreferencesDataStore
import com.example.data.local.SakeenahDatabase
import com.example.data.local.SurahEntity
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.io.File

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class LegacyNoorDataImporterTest {

    @Test
    fun importsLegacyRecordsOnceAndNeverDeletesOriginalDatabase() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val oldDatabaseFile = context.getDatabasePath("noor_al_abad.db")
        val archiveDirectory = File(context.noBackupFilesDir, "noor-legacy-archive")
        val temporaryDirectory = File(context.noBackupFilesDir, "noor-legacy-archive.tmp")
        val preferencesFile = File(context.filesDir, "datastore/noor_preferences.preferences_pb")

        context.deleteDatabase("noor_al_abad.db")
        archiveDirectory.deleteRecursively()
        temporaryDirectory.deleteRecursively()
        preferencesFile.delete()
        context.getSharedPreferences("legacy_noor_archive_state", Context.MODE_PRIVATE)
            .edit().clear().commit()

        oldDatabaseFile.parentFile?.mkdirs()
        val oldDatabase = SQLiteDatabase.openOrCreateDatabase(oldDatabaseFile, null)
        oldDatabase.execSQL(
            "CREATE TABLE journal_entries (id INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, title TEXT NOT NULL, body TEXT NOT NULL, moodKey TEXT NOT NULL, hijriDate TEXT NOT NULL, createdAtMillis INTEGER NOT NULL)"
        )
        oldDatabase.execSQL(
            "CREATE TABLE daily_wird_completions (dateKey TEXT NOT NULL, habitId TEXT NOT NULL, completedAtMillis INTEGER NOT NULL, PRIMARY KEY(dateKey, habitId))"
        )
        oldDatabase.execSQL(
            "CREATE TABLE knowledge_bookmarks (entryId TEXT NOT NULL PRIMARY KEY, savedAtMillis INTEGER NOT NULL)"
        )
        oldDatabase.execSQL(
            "CREATE TABLE quran_tafsir_cache (surahId INTEGER NOT NULL, ayahNumber INTEGER NOT NULL, tafsirText TEXT NOT NULL, footnotes TEXT NOT NULL, sourceVersion TEXT NOT NULL, cachedAtMillis INTEGER NOT NULL, PRIMARY KEY(surahId, ayahNumber))"
        )
        oldDatabase.execSQL(
            "INSERT INTO journal_entries (id, title, body, moodKey, hijriDate, createdAtMillis) VALUES (7, 'تدبر الكهف', 'نص محفوظ', 'CONTEMPLATION', '1448-01-01', 1700000000000)"
        )
        oldDatabase.execSQL(
            "INSERT INTO daily_wird_completions (dateKey, habitId, completedAtMillis) VALUES ('2026-12-01', 'fajr', 1700000001000)"
        )
        oldDatabase.execSQL(
            "INSERT INTO knowledge_bookmarks (entryId, savedAtMillis) VALUES ('legacy-hadith-1', 1700000002000)"
        )
        oldDatabase.execSQL(
            "INSERT INTO quran_tafsir_cache (surahId, ayahNumber, tafsirText, footnotes, sourceVersion, cachedAtMillis) VALUES (18, 10, 'تفسير تجريبي', 'حاشية', 'v1', 1700000003000)"
        )
        oldDatabase.version = 2
        oldDatabase.close()

        val archive = LegacyNoorArchive.archiveIfNeeded(context).getOrThrow()
        assertEquals(4, archive.databaseTables)
        assertEquals(4, archive.databaseRows)
        assertTrue(oldDatabaseFile.exists())

        val targetDatabase = Room.inMemoryDatabaseBuilder(
            context,
            SakeenahDatabase::class.java
        ).allowMainThreadQueries().build()

        try {
            val dao = targetDatabase.sakeenahDao()
            dao.insertSurahs(
                listOf(
                    SurahEntity(
                        number = 18,
                        nameAr = "الكهف",
                        nameEn = "Al-Kahf",
                        nameTr = "Kehf",
                        revelationType = "Meccan",
                        ayahCount = 110,
                        juzStart = 15,
                        pageStart = 293
                    )
                )
            )

            val importer = LegacyNoorDataImporter.importIfNeeded(
                context = context,
                archiveDirectory = File(archive.archiveDirectory),
                database = targetDatabase,
                preferencesStore = LocalPreferencesDataStore(context)
            ).getOrThrow()

            assertFalse(importer.alreadyImported)
            assertEquals(1, importer.journalEntries)
            assertEquals(1, importer.dailyWirdCompletions)
            assertEquals(1, importer.knowledgeBookmarks)
            assertEquals(1, importer.tafsirCacheEntries)

            val journals = dao.observeImportedLegacyJournalEntries().first()
            assertEquals(1, journals.size)
            assertEquals("تدبر الكهف", journals.single().title)
            assertEquals("نص محفوظ", journals.single().body)

            val wird = dao.observeImportedLegacyWirdCompletions().first()
            assertEquals(1, wird.size)
            assertEquals("fajr", wird.single().habitId)

            val knowledge = dao.observeImportedLegacyKnowledgeBookmarks().first()
            assertEquals("legacy-hadith-1", knowledge.single().entryId)

            val tafsir = dao.getImportedLegacyTafsirCache()
            assertEquals(1, tafsir.size)
            assertEquals("تفسير تجريبي", tafsir.single().tafsirText)

            val secondImport = LegacyNoorDataImporter.importIfNeeded(
                context = context,
                archiveDirectory = File(archive.archiveDirectory),
                database = targetDatabase,
                preferencesStore = LocalPreferencesDataStore(context)
            ).getOrThrow()
            assertTrue(secondImport.alreadyImported)
            assertEquals(1, dao.observeImportedLegacyJournalEntries().first().size)
            assertEquals(1, dao.observeImportedLegacyWirdCompletions().first().size)
            assertEquals(1, dao.observeImportedLegacyKnowledgeBookmarks().first().size)
            assertEquals(1, dao.getImportedLegacyTafsirCache().size)
            assertTrue(oldDatabaseFile.exists())
        } finally {
            targetDatabase.close()
        }
    }
}

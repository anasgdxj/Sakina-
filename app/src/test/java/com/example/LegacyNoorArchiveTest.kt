package com.example

import android.content.Context
import android.database.sqlite.SQLiteDatabase
import androidx.test.core.app.ApplicationProvider
import com.example.data.local.LegacyNoorArchive
import kotlinx.coroutines.runBlocking
import org.json.JSONObject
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
class LegacyNoorArchiveTest {
    @Test
    fun archivesLegacyDatabaseWithoutDeletingSourceAndVerifiesRetryIntegrity() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val databaseFile = context.getDatabasePath("noor_al_abad.db")
        val archiveDirectory = File(context.noBackupFilesDir, "noor-legacy-archive")
        val temporaryDirectory = File(context.noBackupFilesDir, "noor-legacy-archive.tmp")
        val dataStoreFile = File(context.filesDir, "datastore/noor_preferences.preferences_pb")

        context.deleteDatabase("noor_al_abad.db")
        archiveDirectory.deleteRecursively()
        temporaryDirectory.deleteRecursively()
        dataStoreFile.delete()
        context.getSharedPreferences("legacy_noor_archive_state", Context.MODE_PRIVATE)
            .edit()
            .clear()
            .commit()

        databaseFile.parentFile?.mkdirs()
        val legacyDatabase = SQLiteDatabase.openOrCreateDatabase(databaseFile, null)
        legacyDatabase.execSQL(
            "CREATE TABLE journal_entries (id INTEGER PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL, moodKey TEXT NOT NULL, hijriDate TEXT NOT NULL, createdAtMillis INTEGER NOT NULL)"
        )
        legacyDatabase.execSQL(
            "INSERT INTO journal_entries (id, title, body, moodKey, hijriDate, createdAtMillis) VALUES (1, 'Test', 'Preserve this note', 'CONTEMPLATION', '1448-01-01', 1234)"
        )
        legacyDatabase.version = 2
        legacyDatabase.close()

        val first = LegacyNoorArchive.archiveIfNeeded(context).getOrThrow()
        assertEquals(1, first.databaseTables)
        assertEquals(1, first.databaseRows)
        assertTrue(databaseFile.exists())
        assertTrue(File(archiveDirectory, "database.json").isFile)
        assertTrue(File(archiveDirectory, "preferences.json").isFile)

        val databaseSnapshot = JSONObject(
            File(archiveDirectory, "database.json").readText(Charsets.UTF_8)
        )
        val journalRows = databaseSnapshot.getJSONArray("tables")
            .getJSONObject(0)
            .getJSONArray("rows")
        assertEquals(1, journalRows.length())

        val second = LegacyNoorArchive.archiveIfNeeded(context).getOrThrow()
        assertTrue(second.alreadyArchived)
        assertTrue(databaseFile.exists())

        val preferencesSnapshot = File(archiveDirectory, "preferences.json")
        preferencesSnapshot.writeText("{corrupted", Charsets.UTF_8)
        val failedVerification = LegacyNoorArchive.archiveIfNeeded(context)
        assertFalse(failedVerification.isSuccess)
        assertTrue(databaseFile.exists())
    }
}

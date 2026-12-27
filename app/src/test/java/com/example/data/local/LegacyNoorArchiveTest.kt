package com.example.data.local

import android.content.Context
import org.json.JSONObject
import androidx.test.core.app.ApplicationProvider
import kotlinx.coroutines.runBlocking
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
class LegacyNoorArchiveTest {
    @Test
    fun createsIntegrityCheckedArchiveAndLeavesOriginalDatabaseUntouched() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val archiveDirectory = File(context.noBackupFilesDir, "noor-legacy-archive")
        val temporaryDirectory = File(context.noBackupFilesDir, "noor-legacy-archive.tmp")
        archiveDirectory.deleteRecursively()
        temporaryDirectory.deleteRecursively()

        val databaseName = "noor_al_abad.db"
        context.deleteDatabase(databaseName)
        val database = context.openOrCreateDatabase(databaseName, Context.MODE_PRIVATE, null)
        database.execSQL(
            "CREATE TABLE journal_entries (id INTEGER PRIMARY KEY, title TEXT NOT NULL, body TEXT NOT NULL)"
        )
        database.execSQL(
            "INSERT INTO journal_entries (id, title, body) VALUES (9, 'يومياتي', 'نص محفوظ')"
        )
        database.version = 2
        database.close()

        try {
            val result = LegacyNoorArchive.archiveIfNeeded(context).getOrThrow()
            assertFalse(result.alreadyArchived)
            assertEquals(1, result.databaseTables)
            assertEquals(1, result.databaseRows)

            val archived = File(result.archiveDirectory)
            val databaseSnapshot = File(archived, "database.json")
            val preferencesSnapshot = File(archived, "preferences.json")
            val manifestFile = File(archived, "manifest.json")
            assertTrue(databaseSnapshot.isFile)
            assertTrue(preferencesSnapshot.isFile)
            assertTrue(manifestFile.isFile)

            val manifest = JSONObject(manifestFile.readText(Charsets.UTF_8))
            assertEquals(sha256(databaseSnapshot), manifest.getString("databaseSha256"))
            assertEquals(sha256(preferencesSnapshot), manifest.getString("preferencesSha256"))

            val reopened = context.openOrCreateDatabase(databaseName, Context.MODE_PRIVATE, null)
            try {
                val cursor = reopened.rawQuery(
                    "SELECT title, body FROM journal_entries WHERE id = 9",
                    null
                )
                cursor.use {
                    assertTrue(it.moveToFirst())
                    assertEquals("يومياتي", it.getString(0))
                    assertEquals("نص محفوظ", it.getString(1))
                }
            } finally {
                reopened.close()
            }

            val repeated = LegacyNoorArchive.archiveIfNeeded(context).getOrThrow()
            assertTrue(repeated.alreadyArchived)
            assertEquals(result.databaseRows, repeated.databaseRows)
        } finally {
            context.deleteDatabase(databaseName)
            archiveDirectory.deleteRecursively()
            temporaryDirectory.deleteRecursively()
        }
    }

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

package com.example.data.local

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class JournalPersistenceTest {
    private lateinit var database: SakeenahDatabase
    private lateinit var dao: SakeenahDao

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        database = Room.inMemoryDatabaseBuilder(
            context,
            SakeenahDatabase::class.java
        ).allowMainThreadQueries().build()
        dao = database.sakeenahDao()
    }

    @After
    fun tearDown() {
        database.close()
    }

    @Test
    fun journalEntriesArePersistedSortedAndDeleted() = runBlocking {
        val older = LocalJournalEntryEntity(
            id = "journal-older",
            title = "Older note",
            body = "Saved locally.",
            moodKey = "reflection",
            hijriDate = "",
            createdAtMillis = 1_700_000_000_000L
        )
        val newer = LocalJournalEntryEntity(
            id = "journal-newer",
            title = "Newer note",
            body = "Also saved locally.",
            moodKey = "gratitude",
            hijriDate = "15 Rajab 1448",
            createdAtMillis = 1_700_000_100_000L
        )

        dao.upsertLocalJournalEntry(older)
        dao.upsertLocalJournalEntry(newer)

        val loaded = dao.getLocalJournalEntries()
        assertEquals(listOf("journal-newer", "journal-older"), loaded.map { it.id })
        assertEquals("Newer note", loaded.first().title)

        dao.deleteLocalJournalEntry(newer.id)
        val remaining = dao.getLocalJournalEntries()
        assertEquals(1, remaining.size)
        assertEquals(older.id, remaining.single().id)
    }

    @Test
    fun upsertReplacesAnEntryWithTheSameIdWithoutCreatingDuplicates() = runBlocking {
        val original = LocalJournalEntryEntity(
            id = "journal-same",
            title = "Original",
            body = "First version.",
            moodKey = "reflection",
            hijriDate = "",
            createdAtMillis = 1_700_000_000_000L
        )
        val edited = original.copy(
            title = "Edited",
            body = "Updated text.",
            createdAtMillis = 1_700_000_100_000L
        )

        dao.upsertLocalJournalEntry(original)
        dao.upsertLocalJournalEntry(edited)

        val loaded = dao.getLocalJournalEntries()
        assertEquals(1, loaded.size)
        assertEquals("Edited", loaded.single().title)
        assertTrue(loaded.single().body.contains("Updated"))
    }
}

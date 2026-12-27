package com.example.data.local

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlinx.coroutines.runBlocking
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class DatabaseUpgradeTest {
    @Test
    fun unsupportedUpgradePreservesOriginalFile() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val databaseName = "sakeenah-upgrade-preservation-test.db"
        context.deleteDatabase(databaseName)

        val original = context.openOrCreateDatabase(
            databaseName,
            Context.MODE_PRIVATE,
            null
        )
        original.execSQL(
            "CREATE TABLE preserved_user_data (id INTEGER PRIMARY KEY, payload TEXT NOT NULL)"
        )
        original.execSQL(
            "INSERT INTO preserved_user_data (id, payload) VALUES (7, 'keep-this-record')"
        )
        original.version = 999
        original.close()

        val roomDatabase = Room.databaseBuilder(
            context,
            SakeenahDatabase::class.java,
            databaseName
        ).allowMainThreadQueries().build()

        val upgradeFailure = runCatching {
            roomDatabase.sakeenahDao().getSurahCount()
        }.exceptionOrNull()

        roomDatabase.close()

        assertNotNull("Room must reject an unsupported future database version.", upgradeFailure)

        val reopened = context.openOrCreateDatabase(
            databaseName,
            Context.MODE_PRIVATE,
            null
        )
        try {
            assertEquals(999, reopened.version)
            val cursor = reopened.rawQuery(
                "SELECT payload FROM preserved_user_data WHERE id = 7",
                null
            )
            cursor.use {
                assertTrue(it.moveToFirst())
                assertEquals("keep-this-record", it.getString(0))
            }
        } finally {
            reopened.close()
            context.deleteDatabase(databaseName)
        }
    }
}

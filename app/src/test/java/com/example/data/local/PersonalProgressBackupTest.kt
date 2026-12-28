package com.example.data.local

import android.content.Context
import androidx.test.core.app.ApplicationProvider
import kotlinx.coroutines.flow.first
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
class PersonalProgressBackupTest {

    @Test
    fun exportsPresenceFlagsAndSavedProgressValues() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)
        store.updateGuestProfileFields(
            lastReadSurah = 18L,
            lastReadAyah = 10L,
            tasbihTotalCount = 42L,
            dailyQuranGoalPages = 6L
        )

        val snapshot = store.personalProgressSnapshot()

        assertEquals(1, snapshot["schemaVersion"])
        assertEquals(true, snapshot["hasReadingPosition"])
        assertEquals(18L, snapshot["lastReadSurah"])
        assertEquals(10L, snapshot["lastReadAyah"])
        assertEquals(true, snapshot["hasTasbihTotal"])
        assertEquals(42L, snapshot["tasbihTotalCount"])
        assertEquals(true, snapshot["hasDailyQuranGoal"])
        assertEquals(6L, snapshot["dailyQuranGoalPages"])
    }

    @Test
    fun mergeKeepsExistingReadingPositionAndGoalButTakesLargestTasbihCount() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)
        store.updateGuestProfileFields(
            lastReadSurah = 33L,
            lastReadAyah = 5L,
            tasbihTotalCount = 100L,
            dailyQuranGoalPages = 8L
        )

        val merged = store.mergePersonalProgressSnapshot(
            mapOf(
                "schemaVersion" to 1,
                "hasReadingPosition" to true,
                "lastReadSurah" to 18L,
                "lastReadAyah" to 10L,
                "hasTasbihTotal" to true,
                "tasbihTotalCount" to 70L,
                "hasDailyQuranGoal" to true,
                "dailyQuranGoalPages" to 4L
            )
        )

        assertEquals(33L, merged["lastReadSurah"])
        assertEquals(5L, merged["lastReadAyah"])
        assertEquals(100L, merged["tasbihTotalCount"])
        assertEquals(8L, merged["dailyQuranGoalPages"])
    }

    @Test
    fun importsProgressOnlyWhenMissingAndNeverDecreasesTasbih() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)

        val merged = store.mergePersonalProgressSnapshot(
            mapOf(
                "schemaVersion" to 1,
                "hasReadingPosition" to true,
                "lastReadSurah" to 2L,
                "lastReadAyah" to 255L,
                "hasTasbihTotal" to true,
                "tasbihTotalCount" to 90L,
                "hasDailyQuranGoal" to true,
                "dailyQuranGoalPages" to 5L
            )
        )

        assertEquals(2L, merged["lastReadSurah"])
        assertEquals(255L, merged["lastReadAyah"])
        assertEquals(90L, merged["tasbihTotalCount"])
        assertEquals(5L, merged["dailyQuranGoalPages"])
    }

    @Test
    fun rejectsInvalidSnapshotBeforeWritingAnyProgress() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        val store = LocalPreferencesDataStore(context)
        val before = store.personalProgressSnapshot()

        try {
            store.mergePersonalProgressSnapshot(
                mapOf(
                    "schemaVersion" to 1,
                    "hasReadingPosition" to true,
                    "lastReadSurah" to 2L,
                    "lastReadAyah" to 999L,
                    "hasTasbihTotal" to true,
                    "tasbihTotalCount" to 10L,
                    "hasDailyQuranGoal" to true,
                    "dailyQuranGoalPages" to 6L
                )
            )
            throw AssertionError("Invalid progress snapshot should have been rejected.")
        } catch (_: IllegalArgumentException) {
            // Expected: validation happens before the DataStore edit transaction.
        }

        val after = store.personalProgressSnapshot()
        assertEquals(before, after)
    }
}

package com.example.data.repository

import android.content.Context
import androidx.room.Room
import androidx.test.core.app.ApplicationProvider
import com.example.data.local.AyahEntity
import com.example.data.local.SakeenahDatabase
import com.example.data.local.SakeenahSeedSurahs
import com.example.data.remote.AlQuranAyahDto
import com.example.data.remote.AlQuranEditionDto
import com.example.data.remote.AlQuranMultiEditionResponse
import com.example.data.remote.AlQuranSurahEditionDto
import com.example.data.remote.QuranApiService
import java.io.IOException
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.runBlocking
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [35])
class QuranCacheTest {
    private val editions = listOf("quran-uthmani", "ar.muyassar", "en.sahih", "tr.diyanet")

    private class FakeApi : QuranApiService {
        var response: AlQuranMultiEditionResponse? = null
        var failure: Throwable? = null
        var calls = 0

        override suspend fun getSurahWithEditions(surahNumber: Int): AlQuranMultiEditionResponse {
            calls += 1
            failure?.let { throw it }
            return checkNotNull(response)
        }
    }

    private fun database(): SakeenahDatabase {
        val context = ApplicationProvider.getApplicationContext<Context>()
        return Room.inMemoryDatabaseBuilder(context, SakeenahDatabase::class.java)
            .allowMainThreadQueries()
            .build()
    }

    private fun firstGlobal(surah: Int): Int =
        SakeenahSeedSurahs.all114Surahs.take(surah - 1).sumOf { it.ayahCount } + 1

    private fun response(
        surahNumber: Int,
        count: Int,
        identifiers: List<String> = editions,
        shortened: String? = null,
        replaceId: Pair<String, String>? = null
    ): AlQuranMultiEditionResponse {
        val surah = SakeenahSeedSurahs.all114Surahs[surahNumber - 1]
        val data = identifiers.map { originalId ->
            val id = if (replaceId?.first == originalId) replaceId.second else originalId
            val size = if (shortened == originalId) count - 1 else count
            val ayahs = (1..size).map { verse ->
                val verseText = when (originalId) {
                    "quran-uthmani" -> "نص عثماني $verse"
                    "ar.muyassar" -> "تفسير عربي $verse"
                    "en.sahih" -> "English translation $verse"
                    else -> "الترجمة التركية $verse"
                }
                AlQuranAyahDto(
                    number = firstGlobal(surahNumber) + verse - 1,
                    text = verseText,
                    numberInSurah = verse,
                    juz = surah.juzStart,
                    page = surah.pageStart,
                    hizbQuarter = 1
                )
            }
            AlQuranSurahEditionDto(
                number = surahNumber,
                name = surah.nameAr,
                englishName = surah.nameEn,
                numberOfAyahs = count,
                ayahs = ayahs,
                edition = AlQuranEditionDto(id)
            )
        }
        return AlQuranMultiEditionResponse(200, "OK", data)
    }

    @Test
    fun cancellationIsPropagated() = runBlocking {
        val db = database()
        try {
            val api = FakeApi()
            val cancellation = CancellationException("Test cancellation")
            api.failure = cancellation
            val repository = QuranRepository(db, api)
            val thrown = try {
                repository.prefetchEssentialOfflineSurahs(listOf(114 to 6))
                null
            } catch (error: CancellationException) {
                error
            }
            assertSame(cancellation, thrown)
        } finally {
            db.close()
        }
    }

    @Test
    fun partialSeedRemainsReadableButNeverCountsAsOfflineReady() = runBlocking {
        val db = database()
        try {
            db.ensureSeeded()
            val dao = db.sakeenahDao()
            val original = dao.getAyahsForSurahSnapshot(18)
            assertEquals(10, original.size)
            val api = FakeApi().apply { failure = IOException("Network unavailable") }
            val repository = QuranRepository(db, api)

            assertFalse(repository.isSurahFullyCached(18, 110))
            assertTrue(repository.ensureSurahCached(18, 110).isFailure)
            assertEquals(original, dao.getAyahsForSurahSnapshot(18))
            assertFalse(repository.isSurahFullyCached(18, 110))
        } finally {
            db.close()
        }
    }

    @Test
    fun rowCountAloneCannotQualifyLegacyCache() = runBlocking {
        val db = database()
        try {
            val dao = db.sakeenahDao()
            val first = firstGlobal(114)
            val rows = (1..6).map { verse ->
                AyahEntity(
                    id = "114:$verse",
                    surahNumber = 114,
                    ayahNumber = verse,
                    globalNumber = if (verse == 6) first else first + verse - 1,
                    uthmaniText = "Uthmani $verse",
                    tafsirAr = "Tafsir $verse",
                    translationEn = "English $verse",
                    translationTr = "Turkish $verse",
                    juz = 30,
                    page = 604,
                    hizbQuarter = 1
                )
            }
            dao.insertAyahs(rows)
            val api = FakeApi().apply { failure = IOException("Network unavailable") }
            val repository = QuranRepository(db, api)

            assertEquals(6, dao.getAyahCountForSurah(114))
            assertFalse(repository.isSurahFullyCached(114, 6))
            assertTrue(repository.ensureSurahCached(114, 6).isFailure)
            assertEquals(rows, dao.getAyahsForSurahSnapshot(114))
        } finally {
            db.close()
        }
    }

    @Test
    fun incompleteEditionDoesNotReplaceReadableSeed() = runBlocking {
        val db = database()
        try {
            db.ensureSeeded()
            val dao = db.sakeenahDao()
            val original = dao.getAyahsForSurahSnapshot(67)
            val api = FakeApi().apply {
                response = response(67, 30, shortened = "en.sahih")
            }
            val repository = QuranRepository(db, api)

            assertTrue(repository.ensureSurahCached(67, 30).isFailure)
            assertEquals(original, dao.getAyahsForSurahSnapshot(67))
            assertFalse(repository.isSurahFullyCached(67, 30))
        } finally {
            db.close()
        }
    }

    @Test
    fun completeDownloadMapsEditionIdsAndReseedingCannotOverwriteIt() = runBlocking {
        val db = database()
        try {
            db.ensureSeeded()
            val dao = db.sakeenahDao()
            val api = FakeApi().apply {
                response = response(67, 30, identifiers = editions.reversed())
            }
            val repository = QuranRepository(db, api)

            assertTrue(repository.ensureSurahCached(67, 30).isSuccess)
            assertTrue(repository.isSurahFullyCached(67, 30))
            val downloaded = dao.getAyahsForSurahSnapshot(67)
            assertEquals(30, downloaded.size)
            assertEquals("نص عثماني 1", downloaded.first().uthmaniText)
            assertEquals("تفسير عربي 1", downloaded.first().tafsirAr)
            assertEquals("English translation 1", downloaded.first().translationEn)
            assertEquals("الترجمة التركية 1", downloaded.first().translationTr)

            db.ensureSeeded()
            assertEquals(downloaded, dao.getAyahsForSurahSnapshot(67))
            assertEquals(0, repository.prefetchEssentialOfflineSurahs(listOf(67 to 30)))
            assertEquals(1, api.calls)
        } finally {
            db.close()
        }
    }

    @Test
    fun incorrectEditionIdentityIsRejectedWithoutReplacingSeed() = runBlocking {
        val db = database()
        try {
            db.ensureSeeded()
            val dao = db.sakeenahDao()
            val original = dao.getAyahsForSurahSnapshot(67)
            val api = FakeApi().apply {
                response = response(67, 30, replaceId = "en.sahih" to "en.invalid")
            }
            val repository = QuranRepository(db, api)

            assertTrue(repository.ensureSurahCached(67, 30).isFailure)
            assertEquals(original, dao.getAyahsForSurahSnapshot(67))
        } finally {
            db.close()
        }
    }
}

package com.example.data.repository

import android.util.Log
import androidx.room.withTransaction
import com.example.audio.ReciterOption
import com.example.data.local.AyahEntity
import com.example.data.local.DhikrEntity
import com.example.data.local.KnowledgeArticleEntity
import com.example.data.local.SakeenahDao
import com.example.data.local.SakeenahDatabase
import com.example.data.local.SakeenahSeedSurahs
import com.example.data.local.SurahEntity
import com.example.data.remote.AlQuranMultiEditionResponse
import com.example.data.remote.QuranApiService
import com.squareup.moshi.Moshi
import com.squareup.moshi.kotlin.reflect.KotlinJsonAdapterFactory
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.flow.Flow
import okhttp3.OkHttpClient
import okhttp3.logging.HttpLoggingInterceptor
import retrofit2.Retrofit
import retrofit2.converter.moshi.MoshiConverterFactory
import java.util.concurrent.TimeUnit

private const val TAG = "QuranRepository"
private val REQUIRED_QURAN_EDITIONS = setOf(
    "quran-uthmani",
    "ar.muyassar",
    "en.sahih",
    "tr.diyanet"
)

class QuranRepository(
    private val database: SakeenahDatabase,
    private val apiService: QuranApiService = createDefaultApiService()
) {
    private val dao: SakeenahDao = database.sakeenahDao()

    suspend fun initializeOfflineCorpus() {
        database.ensureSeeded()
    }

    fun observeAllSurahs(): Flow<List<SurahEntity>> = dao.observeAllSurahs()

    fun observeAyahsForSurah(surahNumber: Int): Flow<List<AyahEntity>> =
        dao.observeAyahsForSurah(surahNumber)

    fun observeAllAdhkar(): Flow<List<DhikrEntity>> = dao.observeAllAdhkar()

    fun observeAllKnowledge(): Flow<List<KnowledgeArticleEntity>> = dao.observeAllKnowledge()

    fun observeCachedSurahCount(): Flow<Int> = dao.observeCachedSurahCount()

    fun observeCachedSurahNumbers(): Flow<List<Int>> = dao.observeCachedSurahNumbers()

    suspend fun prefetchEssentialOfflineSurahs(surahTargets: List<Pair<Int, Int>>): Int {
        var newlyCached = 0
        for ((surahNumber, expectedAyahCount) in surahTargets.distinct()) {
            if (isSurahFullyCached(surahNumber, expectedAyahCount)) continue
            if (ensureSurahCached(surahNumber, expectedAyahCount).isSuccess) {
                newlyCached += 1
            }
        }
        return newlyCached
    }

    suspend fun searchAyahs(query: String): List<AyahEntity> {
        if (query.isBlank()) return emptyList()
        return dao.searchAyahs(query.trim())
    }

    suspend fun searchKnowledge(query: String): List<KnowledgeArticleEntity> {
        if (query.isBlank()) return emptyList()
        return dao.searchKnowledge(query.trim())
    }

    suspend fun isSurahFullyCached(
        surahNumber: Int,
        expectedAyahCount: Int
    ): Boolean {
        val expectedFirstGlobal = expectedFirstGlobalAyah(surahNumber, expectedAyahCount)
            ?: return false
        return isCompleteSurahSnapshot(
            rows = dao.getAyahsForSurahSnapshot(surahNumber),
            surahNumber = surahNumber,
            expectedAyahCount = expectedAyahCount,
            expectedFirstGlobalAyah = expectedFirstGlobal
        )
    }

    suspend fun ensureSurahCached(
        surahNumber: Int,
        expectedAyahCount: Int
    ): Result<Unit> {
        val expectedFirstGlobal = expectedFirstGlobalAyah(surahNumber, expectedAyahCount)
            ?: return Result.failure(
                IllegalArgumentException("Invalid surah number or expected ayah count.")
            )
        val cachedCount = dao.getAyahCountForSurah(surahNumber)
        if (isSurahFullyCached(surahNumber, expectedAyahCount)) {
            return Result.success(Unit)
        }

        return try {
            val response = apiService.getSurahWithEditions(surahNumber)
            val verifiedAyahs = buildVerifiedSurah(
                response = response,
                surahNumber = surahNumber,
                expectedAyahCount = expectedAyahCount,
                expectedFirstGlobalAyah = expectedFirstGlobal
            )

            database.withTransaction {
                dao.deleteAyahsForSurah(surahNumber)
                dao.insertAyahs(verifiedAyahs)
                val storedSnapshot = dao.getAyahsForSurahSnapshot(surahNumber)
                check(
                    isCompleteSurahSnapshot(
                        rows = storedSnapshot,
                        surahNumber = surahNumber,
                        expectedAyahCount = expectedAyahCount,
                        expectedFirstGlobalAyah = expectedFirstGlobal
                    )
                ) {
                    "The stored Quran surah did not pass post-write verification."
                }
            }
            Result.success(Unit)
        } catch (error: CancellationException) {
            throw error
        } catch (error: Exception) {
            Log.w(
                TAG,
                "Surah $surahNumber was not marked offline-ready; existing rows=$cachedCount",
                error
            )
            Result.failure(error)
        }
    }

    private fun expectedFirstGlobalAyah(
        surahNumber: Int,
        expectedAyahCount: Int
    ): Int? {
        val canonicalSurahs = SakeenahSeedSurahs.all114Surahs
        val canonicalSurah = canonicalSurahs.getOrNull(surahNumber - 1) ?: return null
        if (expectedAyahCount <= 0 ||
            canonicalSurah.number != surahNumber ||
            canonicalSurah.ayahCount != expectedAyahCount
        ) {
            return null
        }
        return canonicalSurahs.take(surahNumber - 1).sumOf { it.ayahCount } + 1
    }

    private fun buildVerifiedSurah(
        response: AlQuranMultiEditionResponse,
        surahNumber: Int,
        expectedAyahCount: Int,
        expectedFirstGlobalAyah: Int
    ): List<AyahEntity> {
        require(response.code == 200 && response.status.equals("OK", ignoreCase = true)) {
            "The Quran API did not return a successful response."
        }
        require(response.data.size == REQUIRED_QURAN_EDITIONS.size) {
            "The Quran API returned an unexpected number of editions."
        }

        val editionsByIdentifier = response.data.associateBy {
            it.edition?.identifier?.trim().orEmpty()
        }
        require(
            editionsByIdentifier.size == response.data.size &&
                editionsByIdentifier.keys == REQUIRED_QURAN_EDITIONS
        ) {
            "The Quran API returned missing, duplicated, or unexpected edition identifiers."
        }

        val uthmani = editionsByIdentifier.getValue("quran-uthmani")
        val tafsir = editionsByIdentifier.getValue("ar.muyassar")
        val english = editionsByIdentifier.getValue("en.sahih")
        val turkish = editionsByIdentifier.getValue("tr.diyanet")
        val editions = listOf(uthmani, tafsir, english, turkish)

        editions.forEach { edition ->
            require(edition.number == surahNumber) {
                "An edition belongs to a different surah."
            }
            require(
                edition.numberOfAyahs == expectedAyahCount &&
                    edition.ayahs.size == expectedAyahCount
            ) {
                "An edition is incomplete for surah $surahNumber."
            }
        }

        return (0 until expectedAyahCount).map { index ->
            val verseNumber = index + 1
            val globalNumber = expectedFirstGlobalAyah + index
            val uth = uthmani.ayahs[index]
            val taf = tafsir.ayahs[index]
            val eng = english.ayahs[index]
            val tr = turkish.ayahs[index]
            listOf(uth, taf, eng, tr).forEach { verse ->
                require(
                    verse.numberInSurah == verseNumber &&
                        verse.number == globalNumber &&
                        verse.text.isNotBlank()
                ) {
                    "Quran edition verse order or identity is invalid at $surahNumber:$verseNumber."
                }
                require(
                    verse.juz == uth.juz &&
                        verse.page == uth.page &&
                        verse.hizbQuarter == uth.hizbQuarter
                ) {
                    "Quran edition location metadata is misaligned at $surahNumber:$verseNumber."
                }
            }

            AyahEntity(
                id = "$surahNumber:$verseNumber",
                surahNumber = surahNumber,
                ayahNumber = verseNumber,
                globalNumber = globalNumber,
                uthmaniText = uth.text,
                tafsirAr = taf.text,
                translationEn = eng.text,
                translationTr = tr.text,
                juz = uth.juz,
                page = uth.page,
                hizbQuarter = uth.hizbQuarter
            )
        }
    }

    private fun isCompleteSurahSnapshot(
        rows: List<AyahEntity>,
        surahNumber: Int,
        expectedAyahCount: Int,
        expectedFirstGlobalAyah: Int
    ): Boolean {
        if (rows.size != expectedAyahCount) return false
        return rows.sortedBy { it.ayahNumber }.withIndex().all { (index, ayah) ->
            val verseNumber = index + 1
            ayah.surahNumber == surahNumber &&
                ayah.ayahNumber == verseNumber &&
                ayah.id == "$surahNumber:$verseNumber" &&
                ayah.globalNumber == expectedFirstGlobalAyah + index &&
                ayah.uthmaniText.isNotBlank() &&
                ayah.tafsirAr.isNotBlank() &&
                ayah.translationEn.isNotBlank() &&
                ayah.translationTr.isNotBlank()
        }
    }

    fun audioUrlForAyah(globalAyahNumber: Int, reciter: ReciterOption): String {
        return "https://cdn.islamic.network/quran/audio/128/${reciter.ayahCdnEdition}/$globalAyahNumber.mp3"
    }

    companion object {
        fun createDefaultApiService(): QuranApiService {
            val moshi = Moshi.Builder()
                .addLast(KotlinJsonAdapterFactory())
                .build()
            val logging = HttpLoggingInterceptor().apply {
                level = HttpLoggingInterceptor.Level.BASIC
            }
            val client = OkHttpClient.Builder()
                .connectTimeout(15, TimeUnit.SECONDS)
                .readTimeout(25, TimeUnit.SECONDS)
                .addInterceptor(logging)
                .build()
            return Retrofit.Builder()
                .baseUrl(QuranApiService.BASE_URL)
                .client(client)
                .addConverterFactory(MoshiConverterFactory.create(moshi))
                .build()
                .create(QuranApiService::class.java)
        }
    }
}

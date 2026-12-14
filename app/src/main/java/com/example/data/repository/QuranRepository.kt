package com.example.data.repository

import android.util.Log
import com.example.audio.ReciterOption
import com.example.data.local.AyahEntity
import com.example.data.local.DhikrEntity
import com.example.data.local.KnowledgeArticleEntity
import com.example.data.local.SakeenahDao
import com.example.data.local.SakeenahDatabase
import com.example.data.local.SurahEntity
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
        for ((surahNumber, expectedCount) in surahTargets) {
            val cached = dao.getAyahCountForSurah(surahNumber)
            if (cached >= expectedCount && expectedCount > 0) continue
            val res = ensureSurahCached(surahNumber, expectedCount)
            if (res.isSuccess) newlyCached += 1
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

    suspend fun ensureSurahCached(surahNumber: Int, expectedAyahCount: Int): Result<Unit> {
        val cachedCount = dao.getAyahCountForSurah(surahNumber)
        if (cachedCount >= expectedAyahCount && expectedAyahCount > 0) {
            return Result.success(Unit)
        }
        return try {
            val response = apiService.getSurahWithEditions(surahNumber)
            if (response.data.size < 4) {
                return if (cachedCount > 0) Result.success(Unit)
                else Result.failure(IllegalStateException("Incomplete Surah editions received"))
            }
            val uthmani = response.data[0].ayahs
            val tafsir = response.data[1].ayahs
            val english = response.data[2].ayahs
            val turkish = response.data[3].ayahs

            val entities = uthmani.mapIndexed { idx, ayah ->
                AyahEntity(
                    id = "$surahNumber:${ayah.numberInSurah}",
                    surahNumber = surahNumber,
                    ayahNumber = ayah.numberInSurah,
                    globalNumber = ayah.number,
                    uthmaniText = ayah.text,
                    tafsirAr = tafsir.getOrNull(idx)?.text.orEmpty(),
                    translationEn = english.getOrNull(idx)?.text.orEmpty(),
                    translationTr = turkish.getOrNull(idx)?.text.orEmpty(),
                    juz = ayah.juz,
                    page = ayah.page,
                    hizbQuarter = ayah.hizbQuarter
                )
            }
            dao.insertAyahs(entities)
            Result.success(Unit)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "Failed to fetch Surah $surahNumber online; cachedCount=$cachedCount", e)
            if (cachedCount > 0) Result.success(Unit) else Result.failure(e)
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

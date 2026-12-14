package com.example.data.local

import androidx.room.Dao
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import kotlinx.coroutines.flow.Flow

@Dao
interface SakeenahDao {
    @Query("SELECT * FROM surahs ORDER BY number ASC")
    fun observeAllSurahs(): Flow<List<SurahEntity>>

    @Query("SELECT COUNT(*) FROM surahs")
    suspend fun getSurahCount(): Int

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertSurahs(surahs: List<SurahEntity>)

    @Query("SELECT * FROM ayahs WHERE surahNumber = :surahNumber ORDER BY ayahNumber ASC")
    fun observeAyahsForSurah(surahNumber: Int): Flow<List<AyahEntity>>

    @Query("SELECT COUNT(*) FROM ayahs WHERE surahNumber = :surahNumber")
    suspend fun getAyahCountForSurah(surahNumber: Int): Int

    @Query("SELECT * FROM ayahs WHERE uthmaniText LIKE '%' || :query || '%' OR translationEn LIKE '%' || :query || '%' OR translationTr LIKE '%' || :query || '%' OR tafsirAr LIKE '%' || :query || '%' LIMIT 40")
    suspend fun searchAyahs(query: String): List<AyahEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAyahs(ayahs: List<AyahEntity>)

    @Query("SELECT * FROM adhkar ORDER BY category ASC, id ASC")
    fun observeAllAdhkar(): Flow<List<DhikrEntity>>

    @Query("SELECT * FROM adhkar WHERE category = :category ORDER BY id ASC")
    fun observeAdhkarByCategory(category: String): Flow<List<DhikrEntity>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertAdhkar(items: List<DhikrEntity>)

    @Query("SELECT * FROM knowledge_articles ORDER BY category ASC, id ASC")
    fun observeAllKnowledge(): Flow<List<KnowledgeArticleEntity>>

    @Query("SELECT * FROM knowledge_articles WHERE titleAr LIKE '%' || :query || '%' OR titleEn LIKE '%' || :query || '%' OR bodyAr LIKE '%' || :query || '%' OR sources LIKE '%' || :query || '%' ORDER BY id ASC")
    suspend fun searchKnowledge(query: String): List<KnowledgeArticleEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertKnowledgeArticles(articles: List<KnowledgeArticleEntity>)
}

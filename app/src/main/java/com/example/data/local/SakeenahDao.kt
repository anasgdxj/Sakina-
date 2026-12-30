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

    @Query("SELECT * FROM ayahs WHERE surahNumber = :surahNumber ORDER BY ayahNumber ASC")
    suspend fun getAyahsForSurahSnapshot(surahNumber: Int): List<AyahEntity>

    @Query("DELETE FROM ayahs WHERE surahNumber = :surahNumber")
    suspend fun deleteAyahsForSurah(surahNumber: Int)

    @Query("SELECT COUNT(DISTINCT surahNumber) FROM ayahs")
    fun observeCachedSurahCount(): Flow<Int>

    @Query("SELECT DISTINCT surahNumber FROM ayahs")
    fun observeCachedSurahNumbers(): Flow<List<Int>>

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

    // Complete snapshots used only by the explicit user-controlled backup flow.
    @Query("SELECT * FROM local_bookmarks ORDER BY createdAtMs ASC")
    suspend fun getLocalBookmarksForBackup(): List<LocalBookmarkEntity>

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertBackupLocalBookmarks(items: List<LocalBookmarkEntity>)

    @Query("SELECT * FROM local_khatmah_plans ORDER BY createdAtMs ASC")
    suspend fun getLocalKhatmahPlansForBackup(): List<LocalKhatmahPlanEntity>

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertBackupLocalKhatmahPlans(items: List<LocalKhatmahPlanEntity>)

    @Query("SELECT * FROM local_habit_logs ORDER BY dateKey ASC")
    suspend fun getLocalHabitLogsForBackup(): List<LocalHabitLogEntity>

    @Query("SELECT * FROM local_custom_dhikrs ORDER BY id ASC")
    suspend fun getLocalCustomDhikrsForBackup(): List<LocalCustomDhikrEntity>

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertBackupLocalCustomDhikrs(items: List<LocalCustomDhikrEntity>)

    @Query("SELECT * FROM local_hifz_progress ORDER BY ayahId ASC")
    suspend fun getLocalHifzProgressForBackup(): List<LocalHifzProgressEntity>

    @Query("SELECT * FROM local_research_notes ORDER BY createdAtMs ASC")
    suspend fun getLocalResearchNotesForBackup(): List<LocalResearchNoteEntity>

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun insertBackupLocalResearchNotes(items: List<LocalResearchNoteEntity>)

    // Local Guest Bookmarks
    @Query("SELECT * FROM local_bookmarks ORDER BY createdAtMs DESC")
    fun observeLocalBookmarks(): Flow<List<LocalBookmarkEntity>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertLocalBookmark(item: LocalBookmarkEntity)

    @Query("DELETE FROM local_bookmarks WHERE id = :id")
    suspend fun deleteLocalBookmark(id: String)

    // Local Guest Khatmah Plans
    @Query("SELECT * FROM local_khatmah_plans ORDER BY createdAtMs DESC")
    fun observeLocalKhatmahPlans(): Flow<List<LocalKhatmahPlanEntity>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertLocalKhatmahPlan(plan: LocalKhatmahPlanEntity)

    @Query("UPDATE local_khatmah_plans SET completedPages = :completedPages, status = :status WHERE id = :id")
    suspend fun updateLocalKhatmahProgress(id: String, completedPages: Int, status: String)

    @Query("DELETE FROM local_khatmah_plans WHERE id = :id")
    suspend fun deleteLocalKhatmahPlan(id: String)

    // Local Guest Habit Logs
    @Query("SELECT * FROM local_habit_logs ORDER BY dateKey DESC LIMIT 365")
    fun observeLocalHabitLogs(): Flow<List<LocalHabitLogEntity>>

    @Query("SELECT * FROM local_habit_logs WHERE dateKey = :dateKey LIMIT 1")
    suspend fun getLocalHabitLog(dateKey: String): LocalHabitLogEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertLocalHabitLog(log: LocalHabitLogEntity)

    // Local Guest Custom Dhikrs
    @Query("SELECT * FROM local_custom_dhikrs ORDER BY id DESC")
    fun observeLocalCustomDhikrs(): Flow<List<LocalCustomDhikrEntity>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertLocalCustomDhikr(item: LocalCustomDhikrEntity)

    @Query("UPDATE local_custom_dhikrs SET currentCount = :count WHERE id = :id")
    suspend fun updateLocalCustomDhikrCount(id: String, count: Long)

    @Query("DELETE FROM local_custom_dhikrs WHERE id = :id")
    suspend fun deleteLocalCustomDhikr(id: String)

    // Hifz Spaced Repetition
    @Query("SELECT * FROM local_hifz_progress ORDER BY nextReviewAtMs ASC")
    fun observeAllHifzProgress(): Flow<List<LocalHifzProgressEntity>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertHifzProgress(progress: LocalHifzProgressEntity)

    // Saved AI Research Notes
    @Query("SELECT * FROM local_research_notes ORDER BY createdAtMs DESC")
    fun observeResearchNotes(): Flow<List<LocalResearchNoteEntity>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertResearchNote(note: LocalResearchNoteEntity)

    @Query("DELETE FROM local_research_notes WHERE id = :id")
    suspend fun deleteResearchNote(id: String)


    // Private journal entries.
    @Query("SELECT * FROM local_journal_entries ORDER BY createdAtMillis DESC, id DESC")
    suspend fun getLocalJournalEntries(): List<LocalJournalEntryEntity>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsertLocalJournalEntry(entry: LocalJournalEntryEntity)

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    suspend fun importLocalJournalEntries(entries: List<LocalJournalEntryEntity>)

    @Query("DELETE FROM local_journal_entries WHERE id = :id")
    suspend fun deleteLocalJournalEntry(id: String)

    // Verified Noor archive import and recovery queries.
    @Query("SELECT * FROM surahs WHERE number = :number LIMIT 1")
    suspend fun getSurahByNumber(number: Int): SurahEntity?

    @Query("SELECT * FROM knowledge_articles WHERE id = :id LIMIT 1")
    suspend fun getKnowledgeArticleById(id: String): KnowledgeArticleEntity?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertLocalBookmarks(items: List<LocalBookmarkEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun importLegacyNoorJournalEntries(items: List<LegacyNoorJournalEntryEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun importLegacyNoorWirdCompletions(items: List<LegacyNoorWirdCompletionEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun importLegacyNoorKnowledgeBookmarks(items: List<LegacyNoorKnowledgeBookmarkEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun importLegacyNoorTafsirCache(items: List<LegacyNoorTafsirCacheEntity>)

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertLegacyNoorImportMetadata(item: LegacyNoorImportMetadataEntity)

    @Query("SELECT * FROM legacy_noor_import_metadata WHERE archiveFingerprint = :fingerprint LIMIT 1")
    suspend fun getLegacyNoorImportMetadata(fingerprint: String): LegacyNoorImportMetadataEntity?

    @Query("SELECT * FROM legacy_noor_journal_entries ORDER BY createdAtMillis DESC")
    fun observeImportedLegacyJournalEntries(): Flow<List<LegacyNoorJournalEntryEntity>>

    @Query("SELECT * FROM legacy_noor_journal_entries ORDER BY createdAtMillis DESC")
    suspend fun getImportedLegacyJournalEntries(): List<LegacyNoorJournalEntryEntity>

    @Query("SELECT * FROM legacy_noor_wird_completions ORDER BY dateKey DESC, habitId ASC")
    fun observeImportedLegacyWirdCompletions(): Flow<List<LegacyNoorWirdCompletionEntity>>

    @Query("SELECT * FROM legacy_noor_knowledge_bookmarks ORDER BY savedAtMillis DESC")
    fun observeImportedLegacyKnowledgeBookmarks(): Flow<List<LegacyNoorKnowledgeBookmarkEntity>>

    @Query("SELECT * FROM legacy_noor_tafsir_cache ORDER BY surahId ASC, ayahNumber ASC")
    suspend fun getImportedLegacyTafsirCache(): List<LegacyNoorTafsirCacheEntity>

}

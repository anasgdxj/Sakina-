package com.example.data.local

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase

@Database(
    entities = [
        SurahEntity::class,
        AyahEntity::class,
        DhikrEntity::class,
        KnowledgeArticleEntity::class,
        LocalBookmarkEntity::class,
        LocalKhatmahPlanEntity::class,
        LocalHabitLogEntity::class,
        LocalCustomDhikrEntity::class,
        LocalHifzProgressEntity::class,
        LocalResearchNoteEntity::class
    ],
    version = 2,
    exportSchema = false
)
abstract class SakeenahDatabase : RoomDatabase() {
    abstract fun sakeenahDao(): SakeenahDao

    suspend fun ensureSeeded() {
        val dao = sakeenahDao()
        if (dao.getSurahCount() < 114) {
            dao.insertSurahs(SakeenahSeedSurahs.all114Surahs)
            dao.insertAdhkar(SakeenahSeedCorpus.verifiedAdhkar)
            dao.insertKnowledgeArticles(SakeenahSeedCorpus.knowledgeArticles)
        }
        if (dao.getAyahCountForSurah(1) < 7 || dao.getAyahCountForSurah(18) == 0 || dao.getAyahCountForSurah(67) == 0) {
            dao.insertAyahs(SakeenahSeedCorpus.coreVerifiedAyahs)
        }
    }

    companion object {
        @Volatile
        private var INSTANCE: SakeenahDatabase? = null

        fun getInstance(context: Context): SakeenahDatabase =
            INSTANCE ?: synchronized(this) {
                INSTANCE ?: Room.databaseBuilder(
                    context.applicationContext,
                    SakeenahDatabase::class.java,
                    "sakeenah_offline.db"
                )
                    .fallbackToDestructiveMigration(dropAllTables = true)
                    .build()
                    .also { INSTANCE = it }
            }
    }
}

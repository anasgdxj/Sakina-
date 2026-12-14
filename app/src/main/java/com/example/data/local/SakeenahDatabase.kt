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
        KnowledgeArticleEntity::class
    ],
    version = 1,
    exportSchema = false
)
abstract class SakeenahDatabase : RoomDatabase() {
    abstract fun sakeenahDao(): SakeenahDao

    suspend fun ensureSeeded() {
        val dao = sakeenahDao()
        if (dao.getSurahCount() < 114) {
            dao.insertSurahs(SakeenahSeedSurahs.all114Surahs)
            dao.insertAyahs(SakeenahSeedCorpus.coreVerifiedAyahs)
            dao.insertAdhkar(SakeenahSeedCorpus.verifiedAdhkar)
            dao.insertKnowledgeArticles(SakeenahSeedCorpus.knowledgeArticles)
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
                ).build().also { INSTANCE = it }
            }
    }
}

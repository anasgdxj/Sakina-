package com.example.data.local

import android.content.Context
import androidx.room.Database
import androidx.room.Room
import androidx.room.RoomDatabase
import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

private val MIGRATION_1_2 = object : Migration(1, 2) {
    override fun migrate(database: SupportSQLiteDatabase) {
        database.execSQL("CREATE TABLE IF NOT EXISTS `local_bookmarks` (`id` TEXT NOT NULL, `itemType` TEXT NOT NULL, `title` TEXT NOT NULL, `subtitle` TEXT NOT NULL, `surahNumber` INTEGER NOT NULL, `ayahNumber` INTEGER NOT NULL, `referenceId` TEXT NOT NULL, `note` TEXT, `createdAtMs` INTEGER NOT NULL, PRIMARY KEY(`id`))")
        database.execSQL("CREATE TABLE IF NOT EXISTS `local_khatmah_plans` (`id` TEXT NOT NULL, `title` TEXT NOT NULL, `planType` TEXT NOT NULL, `totalPages` INTEGER NOT NULL, `completedPages` INTEGER NOT NULL, `targetDays` INTEGER NOT NULL, `status` TEXT NOT NULL, `createdAtMs` INTEGER NOT NULL, PRIMARY KEY(`id`))")
        database.execSQL("CREATE TABLE IF NOT EXISTS `local_habit_logs` (`dateKey` TEXT NOT NULL, `fajrDone` INTEGER NOT NULL, `dhuhrDone` INTEGER NOT NULL, `asrDone` INTEGER NOT NULL, `maghribDone` INTEGER NOT NULL, `ishaDone` INTEGER NOT NULL, `morningAdhkarDone` INTEGER NOT NULL, `eveningAdhkarDone` INTEGER NOT NULL, `quranPagesRead` INTEGER NOT NULL, `tasbihCount` INTEGER NOT NULL, `charityOrGoodDeed` INTEGER NOT NULL, PRIMARY KEY(`dateKey`))")
        database.execSQL("CREATE TABLE IF NOT EXISTS `local_custom_dhikrs` (`id` TEXT NOT NULL, `arabicText` TEXT NOT NULL, `sourceNote` TEXT NOT NULL, `targetCount` INTEGER NOT NULL, `currentCount` INTEGER NOT NULL, PRIMARY KEY(`id`))")
        database.execSQL("CREATE TABLE IF NOT EXISTS `local_hifz_progress` (`ayahId` TEXT NOT NULL, `surahNumber` INTEGER NOT NULL, `ayahNumber` INTEGER NOT NULL, `masteryLevel` TEXT NOT NULL, `nextReviewAtMs` INTEGER NOT NULL, `reviewCount` INTEGER NOT NULL, PRIMARY KEY(`ayahId`))")
        database.execSQL("CREATE TABLE IF NOT EXISTS `local_research_notes` (`id` TEXT NOT NULL, `prompt` TEXT NOT NULL, `answer` TEXT NOT NULL, `usedDeepThinking` INTEGER NOT NULL, `createdAtMs` INTEGER NOT NULL, PRIMARY KEY(`id`))")
    }
}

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
                    .addMigrations(MIGRATION_1_2)
                    .build()
                    .also { INSTANCE = it }
            }
    }
}

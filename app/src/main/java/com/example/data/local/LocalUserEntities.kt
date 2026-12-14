package com.example.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "local_bookmarks")
data class LocalBookmarkEntity(
    @PrimaryKey val id: String,
    val itemType: String,
    val title: String,
    val subtitle: String,
    val surahNumber: Int,
    val ayahNumber: Int,
    val referenceId: String,
    val note: String?,
    val createdAtMs: Long
)

@Entity(tableName = "local_khatmah_plans")
data class LocalKhatmahPlanEntity(
    @PrimaryKey val id: String,
    val title: String,
    val planType: String,
    val totalPages: Int,
    val completedPages: Int,
    val targetDays: Int,
    val status: String,
    val createdAtMs: Long
)

@Entity(tableName = "local_habit_logs")
data class LocalHabitLogEntity(
    @PrimaryKey val dateKey: String,
    val fajrDone: Boolean,
    val dhuhrDone: Boolean,
    val asrDone: Boolean,
    val maghribDone: Boolean,
    val ishaDone: Boolean,
    val morningAdhkarDone: Boolean,
    val eveningAdhkarDone: Boolean,
    val quranPagesRead: Long,
    val tasbihCount: Long,
    val charityOrGoodDeed: Boolean
)

@Entity(tableName = "local_custom_dhikrs")
data class LocalCustomDhikrEntity(
    @PrimaryKey val id: String,
    val arabicText: String,
    val sourceNote: String,
    val targetCount: Int,
    val currentCount: Long
)

@Entity(tableName = "local_hifz_progress")
data class LocalHifzProgressEntity(
    @PrimaryKey val ayahId: String, // "${surahNumber}:${ayahNumber}"
    val surahNumber: Int,
    val ayahNumber: Int,
    val masteryLevel: String, // NEW, REVIEWING, MASTERED
    val nextReviewAtMs: Long,
    val reviewCount: Int
)

@Entity(tableName = "local_research_notes")
data class LocalResearchNoteEntity(
    @PrimaryKey val id: String,
    val prompt: String,
    val answer: String,
    val usedDeepThinking: Boolean,
    val createdAtMs: Long
)

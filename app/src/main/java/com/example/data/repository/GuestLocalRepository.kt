package com.example.data.repository

import com.example.data.local.LocalBookmarkEntity
import com.example.data.local.LocalCustomDhikrEntity
import com.example.data.local.LocalHabitLogEntity
import com.example.data.local.LocalHifzProgressEntity
import com.example.data.local.LocalKhatmahPlanEntity
import com.example.data.local.LocalResearchNoteEntity
import com.example.data.local.SakeenahDatabase
import com.example.data.model.BookmarkItem
import com.example.data.model.CustomDhikr
import com.example.data.model.HabitLog
import com.example.data.model.KhatmahPlan
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map
import java.util.UUID

class GuestLocalRepository(database: SakeenahDatabase) {
    private val dao = database.sakeenahDao()

    fun observeBookmarks(): Flow<List<BookmarkItem>> =
        dao.observeLocalBookmarks().map { list ->
            list.map {
                BookmarkItem(
                    id = it.id,
                    userId = "guest_local",
                    itemType = it.itemType,
                    title = it.title,
                    subtitle = it.subtitle,
                    surahNumber = it.surahNumber.toLong(),
                    ayahNumber = it.ayahNumber.toLong(),
                    referenceId = it.referenceId,
                    note = it.note
                )
            }
        }

    suspend fun addBookmark(
        itemType: String,
        title: String,
        subtitle: String,
        surahNumber: Int,
        ayahNumber: Int,
        referenceId: String,
        note: String?
    ) {
        dao.insertLocalBookmark(
            LocalBookmarkEntity(
                id = UUID.randomUUID().toString(),
                itemType = itemType.take(30),
                title = title.take(150),
                subtitle = subtitle.take(200),
                surahNumber = surahNumber,
                ayahNumber = ayahNumber,
                referenceId = referenceId.take(100),
                note = note?.take(500),
                createdAtMs = System.currentTimeMillis()
            )
        )
    }

    suspend fun deleteBookmark(id: String) {
        dao.deleteLocalBookmark(id)
    }

    fun observeKhatmahPlans(): Flow<List<KhatmahPlan>> =
        dao.observeLocalKhatmahPlans().map { list ->
            list.map {
                KhatmahPlan(
                    id = it.id,
                    userId = "guest_local",
                    title = it.title,
                    planType = it.planType,
                    totalPages = it.totalPages.toLong(),
                    completedPages = it.completedPages.toLong(),
                    targetDays = it.targetDays.toLong(),
                    status = it.status
                )
            }
        }

    suspend fun createKhatmahPlan(
        title: String,
        planType: String,
        targetDays: Int,
        totalPages: Int
    ) {
        dao.insertLocalKhatmahPlan(
            LocalKhatmahPlanEntity(
                id = UUID.randomUUID().toString(),
                title = title.trim().ifBlank { "خطة ختمة جديدة" }.take(120),
                planType = planType,
                totalPages = totalPages.coerceIn(1, 604),
                completedPages = 0,
                targetDays = targetDays.coerceIn(1, 1000),
                status = "ACTIVE",
                createdAtMs = System.currentTimeMillis()
            )
        )
    }

    suspend fun advanceKhatmahPlan(plan: KhatmahPlan, addPages: Int) {
        val nextPages = (plan.completedPages + addPages).coerceIn(0, plan.totalPages).toInt()
        val nextStatus = if (nextPages >= plan.totalPages) "COMPLETED" else "ACTIVE"
        dao.updateLocalKhatmahProgress(plan.id, nextPages, nextStatus)
    }

    suspend fun deleteKhatmahPlan(planId: String) {
        dao.deleteLocalKhatmahPlan(planId)
    }

    fun observeHabitLogs(): Flow<List<HabitLog>> =
        dao.observeLocalHabitLogs().map { list ->
            list.map {
                HabitLog(
                    id = it.dateKey,
                    userId = "guest_local",
                    dateKey = it.dateKey,
                    fajrDone = it.fajrDone,
                    dhuhrDone = it.dhuhrDone,
                    asrDone = it.asrDone,
                    maghribDone = it.maghribDone,
                    ishaDone = it.ishaDone,
                    morningAdhkarDone = it.morningAdhkarDone,
                    eveningAdhkarDone = it.eveningAdhkarDone,
                    quranPagesRead = it.quranPagesRead,
                    tasbihCount = it.tasbihCount,
                    charityOrGoodDeed = it.charityOrGoodDeed
                )
            }
        }

    suspend fun upsertHabitLog(log: HabitLog) {
        dao.upsertLocalHabitLog(
            LocalHabitLogEntity(
                dateKey = log.dateKey,
                fajrDone = log.fajrDone,
                dhuhrDone = log.dhuhrDone,
                asrDone = log.asrDone,
                maghribDone = log.maghribDone,
                ishaDone = log.ishaDone,
                morningAdhkarDone = log.morningAdhkarDone,
                eveningAdhkarDone = log.eveningAdhkarDone,
                quranPagesRead = log.quranPagesRead,
                tasbihCount = log.tasbihCount,
                charityOrGoodDeed = log.charityOrGoodDeed
            )
        )
    }

    fun observeCustomDhikrs(): Flow<List<CustomDhikr>> =
        dao.observeLocalCustomDhikrs().map { list ->
            list.map {
                CustomDhikr(
                    id = it.id,
                    userId = "guest_local",
                    arabicText = it.arabicText,
                    sourceNote = it.sourceNote,
                    targetCount = it.targetCount.toLong(),
                    currentCount = it.currentCount
                )
            }
        }

    suspend fun addCustomDhikr(arabicText: String, sourceNote: String, targetCount: Int) {
        dao.insertLocalCustomDhikr(
            LocalCustomDhikrEntity(
                id = UUID.randomUUID().toString(),
                arabicText = arabicText.trim().take(400),
                sourceNote = sourceNote.trim().ifBlank { "ذكر شخصي" }.take(200),
                targetCount = targetCount.coerceIn(1, 10000),
                currentCount = 0L
            )
        )
    }

    suspend fun updateCustomDhikrCount(dhikrId: String, nextCount: Long) {
        dao.updateLocalCustomDhikrCount(dhikrId, nextCount)
    }

    suspend fun deleteCustomDhikr(dhikrId: String) {
        dao.deleteLocalCustomDhikr(dhikrId)
    }

    // Spaced Repetition Hifz Progress
    fun observeAllHifzProgress(): Flow<Map<String, LocalHifzProgressEntity>> =
        dao.observeAllHifzProgress().map { list -> list.associateBy { it.ayahId } }

    suspend fun updateHifzMastery(surahNumber: Int, ayahNumber: Int, level: String) {
        val ayahId = "$surahNumber:$ayahNumber"
        val previous = observeAllHifzProgress().first()[ayahId]
        val intervalDays = when (level) {
            "MASTERED" -> 7L
            "REVIEWING" -> 3L
            else -> 1L
        }
        val nextReview = System.currentTimeMillis() + intervalDays * 24L * 60L * 60L * 1000L
        dao.upsertHifzProgress(
            LocalHifzProgressEntity(
                ayahId = ayahId,
                surahNumber = surahNumber,
                ayahNumber = ayahNumber,
                masteryLevel = level,
                nextReviewAtMs = nextReview,
                reviewCount = (previous?.reviewCount ?: 0) + 1
            )
        )
    }

    // Saved AI Research Notes
    fun observeResearchNotes(): Flow<List<LocalResearchNoteEntity>> = dao.observeResearchNotes()

    suspend fun saveResearchNote(prompt: String, answer: String, usedDeepThinking: Boolean) {
        dao.insertResearchNote(
            LocalResearchNoteEntity(
                id = UUID.randomUUID().toString(),
                prompt = prompt.trim().take(300),
                answer = answer.trim().take(8000),
                usedDeepThinking = usedDeepThinking,
                createdAtMs = System.currentTimeMillis()
            )
        )
    }

    suspend fun deleteResearchNote(id: String) {
        dao.deleteResearchNote(id)
    }
}

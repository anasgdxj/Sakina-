package com.example.data.model

import androidx.annotation.Keep
import com.google.firebase.Timestamp
import com.google.firebase.firestore.DocumentId
import com.google.firebase.firestore.IgnoreExtraProperties
import com.google.firebase.firestore.ServerTimestamp

@Keep
@IgnoreExtraProperties
data class UserProfile(
    @DocumentId val id: String = "",
    val userId: String = "",
    val displayName: String = "",
    val language: String = "ar",
    val themeMode: String = "dark",
    val calculationMethod: String = "UMM_AL_QURA",
    val cityName: String = "Makkah",
    val latitude: Double = 21.4225,
    val longitude: Double = 39.8262,
    val dailyQuranGoalPages: Long = 4L,
    val lastReadSurah: Long = 1L,
    val lastReadAyah: Long = 1L,
    val tasbihTotalCount: Long = 0L,
    val notificationsEnabled: Boolean = false,
    @ServerTimestamp val createdAt: Timestamp? = null,
    @ServerTimestamp val updatedAt: Timestamp? = null
)

@Keep
@IgnoreExtraProperties
data class BookmarkItem(
    @DocumentId val id: String = "",
    val userId: String = "",
    val itemType: String = "QURAN_AYAH",
    val title: String = "",
    val subtitle: String = "",
    val surahNumber: Long = 0L,
    val ayahNumber: Long = 0L,
    val referenceId: String = "",
    val note: String? = null,
    @ServerTimestamp val createdAt: Timestamp? = null,
    @ServerTimestamp val updatedAt: Timestamp? = null
)

@Keep
@IgnoreExtraProperties
data class KhatmahPlan(
    @DocumentId val id: String = "",
    val userId: String = "",
    val title: String = "",
    val planType: String = "KHATMAH",
    val targetDays: Long = 30L,
    val completedPages: Long = 0L,
    val totalPages: Long = 604L,
    val dailyTargetPages: Long = 20L,
    val status: String = "ACTIVE",
    @ServerTimestamp val createdAt: Timestamp? = null,
    @ServerTimestamp val updatedAt: Timestamp? = null
)

@Keep
@IgnoreExtraProperties
data class HabitLog(
    @DocumentId val id: String = "",
    val userId: String = "",
    val dateKey: String = "",
    val fajrDone: Boolean = false,
    val dhuhrDone: Boolean = false,
    val asrDone: Boolean = false,
    val maghribDone: Boolean = false,
    val ishaDone: Boolean = false,
    val quranPagesRead: Long = 0L,
    val morningAdhkarDone: Boolean = false,
    val eveningAdhkarDone: Boolean = false,
    val tasbihCount: Long = 0L,
    val charityOrGoodDeed: Boolean = false,
    @ServerTimestamp val createdAt: Timestamp? = null,
    @ServerTimestamp val updatedAt: Timestamp? = null
)

@Keep
@IgnoreExtraProperties
data class CustomDhikr(
    @DocumentId val id: String = "",
    val userId: String = "",
    val arabicText: String = "",
    val sourceNote: String = "",
    val targetCount: Long = 33L,
    val currentCount: Long = 0L,
    @ServerTimestamp val createdAt: Timestamp? = null,
    @ServerTimestamp val updatedAt: Timestamp? = null
)

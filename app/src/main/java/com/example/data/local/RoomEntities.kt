package com.example.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "surahs")
data class SurahEntity(
    @PrimaryKey val number: Int,
    val nameAr: String,
    val nameEn: String,
    val nameTr: String,
    val revelationType: String, // "Meccan" or "Medinan"
    val ayahCount: Int,
    val juzStart: Int,
    val pageStart: Int
)

@Entity(tableName = "ayahs")
data class AyahEntity(
    @PrimaryKey val id: String, // "${surahNumber}:${ayahNumber}"
    val surahNumber: Int,
    val ayahNumber: Int,
    val globalNumber: Int,
    val uthmaniText: String,
    val tafsirAr: String,
    val translationEn: String,
    val translationTr: String,
    val juz: Int,
    val page: Int,
    val hizbQuarter: Int
)

@Entity(tableName = "adhkar")
data class DhikrEntity(
    @PrimaryKey val id: String,
    val category: String, // MORNING, EVENING, SLEEP, WAKEUP, POST_PRAYER, TRAVEL, QURANIC_DUA, PROPHETIC_DUA
    val titleAr: String,
    val titleEn: String,
    val titleTr: String,
    val arabicText: String,
    val translationEn: String,
    val translationTr: String,
    val recommendedCount: Int,
    val sourceCitation: String,
    val authenticityGrade: String
)

@Entity(tableName = "knowledge_articles")
data class KnowledgeArticleEntity(
    @PrimaryKey val id: String,
    val category: String, // TAFSIR, HADITH, SEERAH, PROPHETS, FIQH, AQEEDAH, AKHLAQ, QA
    val titleAr: String,
    val titleEn: String,
    val titleTr: String,
    val summaryAr: String,
    val summaryEn: String,
    val summaryTr: String,
    val bodyAr: String,
    val bodyEn: String,
    val bodyTr: String,
    val sources: String,
    val consensusStatus: String, // AGREED_UPON or SCHOLARLY_DIFFERENCE
    val scholarlyNoteAr: String,
    val scholarlyNoteEn: String,
    val scholarlyNoteTr: String
)


@Entity(tableName = "local_journal_entries")
data class LocalJournalEntryEntity(
    @PrimaryKey val id: String,
    val title: String,
    val body: String,
    val moodKey: String,
    val hijriDate: String,
    val createdAtMillis: Long
)

package com.example.data.local

import androidx.room.Entity
import androidx.room.PrimaryKey

@Entity(tableName = "legacy_noor_journal_entries")
data class LegacyNoorJournalEntryEntity(
    @PrimaryKey val legacyId: Long,
    val title: String,
    val body: String,
    val moodKey: String,
    val hijriDate: String,
    val createdAtMillis: Long
)

@Entity(tableName = "legacy_noor_wird_completions", primaryKeys = ["dateKey", "habitId"])
data class LegacyNoorWirdCompletionEntity(
    val dateKey: String,
    val habitId: String,
    val completedAtMillis: Long
)

@Entity(tableName = "legacy_noor_knowledge_bookmarks")
data class LegacyNoorKnowledgeBookmarkEntity(
    @PrimaryKey val entryId: String,
    val savedAtMillis: Long
)

@Entity(tableName = "legacy_noor_tafsir_cache", primaryKeys = ["surahId", "ayahNumber"])
data class LegacyNoorTafsirCacheEntity(
    val surahId: Int,
    val ayahNumber: Int,
    val tafsirText: String,
    val footnotes: String,
    val sourceVersion: String,
    val cachedAtMillis: Long
)

@Entity(tableName = "legacy_noor_import_metadata")
data class LegacyNoorImportMetadataEntity(
    @PrimaryKey val archiveFingerprint: String,
    val importedAtMs: Long,
    val sourceDatabaseVersion: Int,
    val preferenceEntries: Int,
    val journalCount: Int,
    val wirdCount: Int,
    val knowledgeBookmarkCount: Int,
    val tafsirCount: Int,
    val quranBookmarkCount: Int,
    val unknownTablesJson: String
)

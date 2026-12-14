package com.example.data.local

import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.util.Base64
import android.util.Log
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.withContext
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest

private const val TAG = "LegacyNoorArchive"
private const val ARCHIVE_VERSION = 1
private const val STATE_PREFS = "legacy_noor_archive_state"
private const val STATE_VERSION_KEY = "archive_version"
private const val ARCHIVE_DIR_NAME = "noor-legacy-archive"
private const val DATABASE_FILE_NAME = "noor_al_abad.db"

private val archiveMutex = Mutex()

private val Context.legacyNoorPreferences by preferencesDataStore(name = "noor_preferences")

data class LegacyNoorArchiveResult(
    val archiveDirectory: String,
    val databaseTables: Int,
    val databaseRows: Int,
    val preferenceEntries: Int,
    val alreadyArchived: Boolean
)

object LegacyNoorArchive {
    suspend fun archiveIfNeeded(context: Context): Result<LegacyNoorArchiveResult> =
        withContext(Dispatchers.IO) {
            archiveMutex.withLock {
                runCatching {
                    val appContext = context.applicationContext
                    val archiveDirectory = File(appContext.noBackupFilesDir, ARCHIVE_DIR_NAME)
                    val state = appContext.getSharedPreferences(STATE_PREFS, Context.MODE_PRIVATE)

                    if (archiveDirectory.exists()) {
                        val existing = verifyArchive(archiveDirectory)
                        if (existing != null) {
                            check(state.edit().putInt(STATE_VERSION_KEY, ARCHIVE_VERSION).commit()) {
                                "Could not persist archive completion state"
                            }
                            return@runCatching existing.copy(alreadyArchived = true)
                        }
                        error("An existing legacy archive failed integrity verification; source data was left untouched")
                    }

                    val temporaryDirectory = File(appContext.noBackupFilesDir, "$ARCHIVE_DIR_NAME.tmp")
                    if (temporaryDirectory.exists() && !temporaryDirectory.deleteRecursively()) {
                        error("Could not clear incomplete temporary archive")
                    }
                    check(temporaryDirectory.mkdirs()) { "Could not create temporary archive directory" }

                    try {
                        val databaseFile = appContext.getDatabasePath(DATABASE_FILE_NAME)
                        val databaseSnapshot = readLegacyDatabase(databaseFile)
                        val preferencesSnapshot = readLegacyPreferences(appContext)

                        val databaseOutput = File(temporaryDirectory, "database.json")
                        val preferencesOutput = File(temporaryDirectory, "preferences.json")
                        databaseOutput.writeText(databaseSnapshot.first.toString(), Charsets.UTF_8)
                        preferencesOutput.writeText(preferencesSnapshot.toString(), Charsets.UTF_8)

                        val manifest = JSONObject()
                            .put("archiveVersion", ARCHIVE_VERSION)
                            .put("sourceDatabase", DATABASE_FILE_NAME)
                            .put("sourceDatabaseVersion", databaseSnapshot.second)
                            .put("databaseTables", databaseSnapshot.third.first)
                            .put("databaseRows", databaseSnapshot.third.second)
                            .put("preferenceEntries", preferencesSnapshot.getJSONArray("entries").length())
                            .put("databaseSha256", sha256(databaseOutput))
                            .put("preferencesSha256", sha256(preferencesOutput))
                            .put("createdAtMillis", System.currentTimeMillis())

                        File(temporaryDirectory, "manifest.json").writeText(manifest.toString(), Charsets.UTF_8)
                        check(verifyArchive(temporaryDirectory) != null) {
                            "Archive integrity verification failed"
                        }
                        check(temporaryDirectory.renameTo(archiveDirectory)) {
                            "Could not finalize legacy archive"
                        }
                        check(state.edit().putInt(STATE_VERSION_KEY, ARCHIVE_VERSION).commit()) {
                            "Archive was written but completion state could not be saved; retry is safe"
                        }

                        LegacyNoorArchiveResult(
                            archiveDirectory = archiveDirectory.absolutePath,
                            databaseTables = databaseSnapshot.third.first,
                            databaseRows = databaseSnapshot.third.second,
                            preferenceEntries = preferencesSnapshot.getJSONArray("entries").length(),
                            alreadyArchived = false
                        )
                    } catch (error: Throwable) {
                        temporaryDirectory.deleteRecursively()
                        throw error
                    }
                }.onFailure { error ->
                    if (error is CancellationException) throw error
                    Log.e(TAG, "Legacy data archive failed; original data was not intentionally modified", error)
                }
            }
        }

    private fun readLegacyDatabase(databaseFile: File): Triple<JSONObject, Int, Pair<Int, Int>> {
        if (!databaseFile.exists()) {
            return Triple(
                JSONObject()
                    .put("databasePresent", false)
                    .put("tables", JSONArray()),
                0,
                0 to 0
            )
        }

        val database = SQLiteDatabase.openDatabase(
            databaseFile.absolutePath,
            null,
            SQLiteDatabase.OPEN_READONLY
        )
        try {
            val databaseVersion = database.version
            val tables = JSONArray()
            var tableCount = 0
            var totalRows = 0

            database.rawQuery(
                "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' AND name != 'android_metadata' ORDER BY name",
                null
            ).use { tableCursor ->
                while (tableCursor.moveToNext()) {
                    val tableName = tableCursor.getString(0)
                    val tableObject = JSONObject().put("name", tableName)
                    val columns = JSONArray()
                    val rows = JSONArray()

                    database.rawQuery("SELECT * FROM ${quoteIdentifier(tableName)}", null).use { rowCursor ->
                        for (index in 0 until rowCursor.columnCount) {
                            columns.put(rowCursor.getColumnName(index))
                        }
                        while (rowCursor.moveToNext()) {
                            val row = JSONArray()
                            for (index in 0 until rowCursor.columnCount) {
                                row.put(readTypedCell(rowCursor, index))
                            }
                            rows.put(row)
                            totalRows++
                        }
                    }

                    tableObject.put("columns", columns)
                    tableObject.put("rows", rows)
                    tables.put(tableObject)
                    tableCount++
                }
            }

            return Triple(
                JSONObject()
                    .put("databasePresent", true)
                    .put("userVersion", databaseVersion)
                    .put("tables", tables),
                databaseVersion,
                tableCount to totalRows
            )
        } finally {
            database.close()
        }
    }

    private fun readTypedCell(cursor: Cursor, index: Int): JSONObject {
        return when (cursor.getType(index)) {
            Cursor.FIELD_TYPE_NULL -> JSONObject().put("type", "null")
            Cursor.FIELD_TYPE_INTEGER -> JSONObject()
                .put("type", "integer")
                .put("value", cursor.getLong(index))
            Cursor.FIELD_TYPE_FLOAT -> JSONObject()
                .put("type", "float")
                .put("value", cursor.getDouble(index))
            Cursor.FIELD_TYPE_STRING -> JSONObject()
                .put("type", "string")
                .put("value", cursor.getString(index))
            Cursor.FIELD_TYPE_BLOB -> JSONObject()
                .put("type", "blob")
                .put("base64", Base64.encodeToString(cursor.getBlob(index), Base64.NO_WRAP))
            else -> error("Unsupported SQLite column type")
        }
    }

    private suspend fun readLegacyPreferences(context: Context): JSONObject {
        val preferences = context.legacyNoorPreferences.data.first()
        val entries = JSONArray()

        preferences.asMap().entries
            .sortedBy { it.key.name }
            .forEach { (key, value) ->
                entries.put(encodePreference(key.name, value))
            }

        return JSONObject()
            .put("storeName", "noor_preferences")
            .put("entries", entries)
    }

    private fun encodePreference(name: String, value: Any): JSONObject {
        val entry = JSONObject().put("key", name)
        when (value) {
            is String -> entry.put("type", "string").put("value", value)
            is Boolean -> entry.put("type", "boolean").put("value", value)
            is Int -> entry.put("type", "int").put("value", value)
            is Long -> entry.put("type", "long").put("value", value)
            is Float -> entry.put("type", "float").put("value", value.toDouble())
            is Double -> entry.put("type", "double").put("value", value)
            is Set<*> -> {
                val values = JSONArray()
                value.filterIsInstance<String>().sorted().forEach(values::put)
                entry.put("type", "string_set").put("value", values)
            }
            else -> error("Unsupported DataStore preference value type for key: $name")
        }
        return entry
    }

    private fun verifyArchive(directory: File): LegacyNoorArchiveResult? {
        return runCatching {
            val manifestFile = File(directory, "manifest.json")
            val databaseFile = File(directory, "database.json")
            val preferencesFile = File(directory, "preferences.json")
            check(manifestFile.isFile && databaseFile.isFile && preferencesFile.isFile)

            val manifest = JSONObject(manifestFile.readText(Charsets.UTF_8))
            check(manifest.getInt("archiveVersion") == ARCHIVE_VERSION)
            check(manifest.getString("databaseSha256") == sha256(databaseFile))
            check(manifest.getString("preferencesSha256") == sha256(preferencesFile))

            val database = JSONObject(databaseFile.readText(Charsets.UTF_8))
            val preferences = JSONObject(preferencesFile.readText(Charsets.UTF_8))
            LegacyNoorArchiveResult(
                archiveDirectory = directory.absolutePath,
                databaseTables = database.getJSONArray("tables").length(),
                databaseRows = manifest.getInt("databaseRows"),
                preferenceEntries = preferences.getJSONArray("entries").length(),
                alreadyArchived = true
            )
        }.getOrNull()
    }

    private fun sha256(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use { input ->
            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { byte -> "%02x".format(byte) }
    }

    private fun quoteIdentifier(identifier: String): String =
        "\"" + identifier.replace("\"", "\"\"") + "\""
}

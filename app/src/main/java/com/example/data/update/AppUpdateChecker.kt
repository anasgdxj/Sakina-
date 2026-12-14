package com.example.data.update

import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.BufferedOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import java.security.MessageDigest

sealed interface UpdateCheckResult {
    data class Available(
        val versionName: String,
        val versionCode: Int,
        val downloadUrl: String,
        val releaseNotes: String,
        val sha256: String,
        val sizeBytes: Long,
        val forceUpdate: Boolean,
        val releaseTag: String = "",
        val publishedAt: String = "",
        val minimumVersionCode: Int = 1
    ) : UpdateCheckResult

    data class UpToDate(
        val currentVersionName: String,
        val currentVersionCode: Int
    ) : UpdateCheckResult

    data class Failed(
        val reasonArabic: String = "تعذر الاتصال بخادم التحديثات. تحقق من الإنترنت ثم أعد المحاولة."
    ) : UpdateCheckResult
}

data class AppUpdateUiState(
    val checkResult: UpdateCheckResult? = null,
    val isChecking: Boolean = false,
    val isDownloading: Boolean = false,
    val downloadedBytes: Long = 0L,
    val totalBytes: Long = 0L,
    val verifiedApkFile: File? = null,
    val downloadErrorArabic: String? = null,
    val checkedAtMillis: Long? = null
) {
    val downloadProgress: Float
        get() = if (totalBytes > 0L) {
            (downloadedBytes.toFloat() / totalBytes.toFloat()).coerceIn(0f, 1f)
        } else {
            0f
        }
}

object AppUpdateChecker {
    const val MANIFEST_URL = "https://noor-alabad.pages.dev/update.json"
    const val WEBSITE_DOWNLOAD_PAGE_URL = "https://noor-alabad.pages.dev/#download"
    private const val EXPECTED_PACKAGE = "com.aistudio.nooralabad.qmrkzt"
    private const val EXPECTED_DOWNLOAD_HOST = "noor-alabad.pages.dev"
    private const val EXPECTED_DOWNLOAD_PATH = "/downloads/app-release.apk"
    private const val UPDATES_DIR_NAME = "updates"
    private const val MAX_MANIFEST_BYTES = 64 * 1024
    private const val MAX_APK_BYTES = 25L * 1024L * 1024L

    suspend fun check(
        currentVersionName: String,
        currentVersionCode: Int,
        expectedPackage: String = EXPECTED_PACKAGE
    ): UpdateCheckResult = withContext(Dispatchers.IO) {
        var connection: HttpURLConnection? = null
        try {
            connection = (URL(MANIFEST_URL).openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 10_000
                readTimeout = 10_000
                useCaches = false
                setRequestProperty("Accept", "application/json")
                setRequestProperty("Cache-Control", "no-cache")
            }

            val code = connection.responseCode
            if (code !in 200..299) {
                return@withContext UpdateCheckResult.Failed(
                    "تعذر الوصول إلى خادم التحديثات (رمز $code). أعد المحاولة لاحقاً."
                )
            }

            val jsonText = connection.inputStream.bufferedReader(Charsets.UTF_8).use { reader ->
                val result = StringBuilder()
                val buffer = CharArray(4_096)
                while (true) {
                    val count = reader.read(buffer)
                    if (count < 0) break
                    result.append(buffer, 0, count)
                    if (result.length > MAX_MANIFEST_BYTES) {
                        throw IOException("Update manifest is too large.")
                    }
                }
                result.toString()
            }

            parseManifestJson(
                jsonText = jsonText,
                currentVersionName = currentVersionName,
                currentVersionCode = currentVersionCode,
                expectedPackage = expectedPackage
            )
        } catch (cancelled: CancellationException) {
            throw cancelled
        } catch (_: IllegalArgumentException) {
            UpdateCheckResult.Failed("بيانات بيان التحديث غير مكتملة أو غير مطابقة لهوية التطبيق.")
        } catch (_: IOException) {
            UpdateCheckResult.Failed("تعذر الاتصال بخادم التحديثات. تحقق من الإنترنت ثم أعد المحاولة.")
        } catch (_: Exception) {
            UpdateCheckResult.Failed("حدث خطأ غير متوقع أثناء فحص التحديثات.")
        } finally {
            connection?.disconnect()
        }
    }

    fun parseManifestJson(
        jsonText: String,
        currentVersionName: String,
        currentVersionCode: Int,
        expectedPackage: String = EXPECTED_PACKAGE
    ): UpdateCheckResult {
        val fields = parseFlatJsonObject(jsonText)
        val packageName = fields.requireString("packageName")
        val versionName = fields.requireString("versionName")
        val versionCodeLong = fields.requireLong("versionCode")
        require(versionCodeLong in 1L..Int.MAX_VALUE.toLong()) { "Invalid version code" }
        val versionCode = versionCodeLong.toInt()
        val downloadUrl = fields.requireString("downloadUrl")
        val sha256 = fields.requireString("sha256")
        val sizeBytes = fields.requireLong("sizeBytes")
        val releaseNotes = fields.optionalString("releaseNotes").take(1_500)
        val releaseTag = fields.optionalString("releaseTag").take(64)
        val publishedAt = fields.optionalString("publishedAt").take(64)
        val minimumVersionCodeLong = fields.optionalLong("minimumVersionCode", 1L)
        require(minimumVersionCodeLong in 1L..Int.MAX_VALUE.toLong()) { "Invalid minimum version code" }
        val minimumVersionCode = minimumVersionCodeLong.toInt()
        val manifestForceUpdate = fields.optionalBoolean("forceUpdate", false)

        require(packageName == expectedPackage) { "Package mismatch" }
        require(versionName.isNotBlank() && versionCode > 0) { "Invalid version" }
        require(sha256.matches(Regex("^[a-fA-F0-9]{64}$"))) { "Invalid sha256" }
        require(sizeBytes in 1L..MAX_APK_BYTES) { "Invalid size" }

        val downloadUri = URI(downloadUrl)
        require(downloadUri.scheme == "https") { "Non-https downloadUrl" }
        require(downloadUri.host == EXPECTED_DOWNLOAD_HOST) { "Untrusted host" }
        require(downloadUri.userInfo == null) { "Download URL must not contain user info" }
        require(downloadUri.port == -1 || downloadUri.port == 443) { "Unexpected download port" }
        require(downloadUri.rawQuery == null && downloadUri.rawFragment == null) { "Unexpected URL query or fragment" }
        require(downloadUri.path == EXPECTED_DOWNLOAD_PATH) { "Unexpected path" }

        val effectiveForceUpdate = manifestForceUpdate || (currentVersionCode < minimumVersionCode)

        return if (versionCode > currentVersionCode) {
            UpdateCheckResult.Available(
                versionName = versionName,
                versionCode = versionCode,
                downloadUrl = downloadUri.toASCIIString(),
                releaseNotes = releaseNotes,
                sha256 = sha256.lowercase(),
                sizeBytes = sizeBytes,
                forceUpdate = effectiveForceUpdate,
                releaseTag = releaseTag,
                publishedAt = publishedAt,
                minimumVersionCode = minimumVersionCode
            )
        } else {
            UpdateCheckResult.UpToDate(
                currentVersionName = currentVersionName,
                currentVersionCode = currentVersionCode
            )
        }
    }

    fun findCachedVerifiedApk(
        update: UpdateCheckResult.Available,
        cacheDir: File
    ): File? {
        val updateDirectory = File(cacheDir, UPDATES_DIR_NAME)
        if (!updateDirectory.isDirectory) return null

        val targetName = apkFilenameFor(update.versionCode)
        cleanupStaleUpdateFiles(updateDirectory, keepFilename = targetName)

        val apkFile = File(updateDirectory, targetName)
        if (!apkFile.isFile || apkFile.length() != update.sizeBytes) {
            if (apkFile.exists()) apkFile.delete()
            return null
        }

        val actualSha256 = runCatching { sha256Hex(apkFile) }.getOrNull()
        return if (actualSha256 != null && actualSha256.equals(update.sha256, ignoreCase = true)) {
            apkFile
        } else {
            apkFile.delete()
            null
        }
    }

    suspend fun downloadAndVerify(
        update: UpdateCheckResult.Available,
        cacheDir: File,
        onProgress: (downloadedBytes: Long, totalBytes: Long) -> Unit = { _, _ -> }
    ): File = withContext(Dispatchers.IO) {
        val uri = URI(update.downloadUrl)
        require(uri.scheme == "https")
        require(uri.host == EXPECTED_DOWNLOAD_HOST)
        require(uri.path == EXPECTED_DOWNLOAD_PATH)
        require(update.sizeBytes in 1L..MAX_APK_BYTES)
        require(update.sha256.matches(Regex("^[a-fA-F0-9]{64}$")))

        findCachedVerifiedApk(update, cacheDir)?.let { cached ->
            onProgress(update.sizeBytes, update.sizeBytes)
            return@withContext cached
        }

        val updateDirectory = File(cacheDir, UPDATES_DIR_NAME)
        if (!updateDirectory.exists() && !updateDirectory.mkdirs()) {
            throw IOException("Unable to create update cache directory.")
        }

        val targetName = apkFilenameFor(update.versionCode)
        val apkFile = File(updateDirectory, targetName)
        val temporaryFile = File(updateDirectory, "$targetName.part")
        var connection: HttpURLConnection? = null

        try {
            connection = (URL(uri.toASCIIString()).openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 15_000
                readTimeout = 30_000
                useCaches = false
                instanceFollowRedirects = false
                setRequestProperty("Accept", "application/vnd.android.package-archive")
                setRequestProperty("Accept-Encoding", "identity")
            }

            if (connection.responseCode != HttpURLConnection.HTTP_OK) {
                throw IOException("APK download failed with HTTP ${connection.responseCode}.")
            }

            val contentLength = connection.contentLengthLong
            if (contentLength > 0L && contentLength != update.sizeBytes) {
                throw IOException("APK size does not match the update manifest.")
            }

            val digest = MessageDigest.getInstance("SHA-256")
            var downloadedBytes = 0L
            var lastReportedBytes = -1L
            onProgress(0L, update.sizeBytes)

            connection.inputStream.use { input ->
                BufferedOutputStream(FileOutputStream(temporaryFile)).use { output ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val count = input.read(buffer)
                        if (count < 0) break
                        downloadedBytes += count
                        if (downloadedBytes > update.sizeBytes || downloadedBytes > MAX_APK_BYTES) {
                            throw IOException("APK exceeds the expected download size.")
                        }
                        digest.update(buffer, 0, count)
                        output.write(buffer, 0, count)
                        if (downloadedBytes - lastReportedBytes >= 64 * 1024 || downloadedBytes == update.sizeBytes) {
                            lastReportedBytes = downloadedBytes
                            onProgress(downloadedBytes, update.sizeBytes)
                        }
                    }
                }
            }

            if (downloadedBytes != update.sizeBytes) {
                throw IOException("APK download is incomplete.")
            }

            val actualSha256 = digest.digest().joinToString("") { "%02x".format(it.toInt() and 0xff) }
            if (!actualSha256.equals(update.sha256, ignoreCase = true)) {
                throw SecurityException("APK SHA-256 verification failed.")
            }

            if (apkFile.exists() && !apkFile.delete()) {
                throw IOException("Unable to replace the cached APK.")
            }
            if (!temporaryFile.renameTo(apkFile)) {
                throw IOException("Unable to finalize the verified APK.")
            }
            cleanupStaleUpdateFiles(updateDirectory, keepFilename = targetName)
            onProgress(update.sizeBytes, update.sizeBytes)
            apkFile
        } catch (error: Exception) {
            temporaryFile.delete()
            throw error
        } finally {
            connection?.disconnect()
        }
    }

    fun sha256Hex(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        val buffer = ByteArray(64 * 1024)
        FileInputStream(file).use { input ->
            while (true) {
                val read = input.read(buffer)
                if (read < 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it.toInt() and 0xff) }
    }

    fun formatMegabytesArabic(bytes: Long): String {
        if (bytes <= 0L) return "٠ م.ب"
        val mb = bytes.toDouble() / (1024.0 * 1024.0)
        return String.format(java.util.Locale.US, "%.1f م.ب", mb)
    }

    private fun apkFilenameFor(versionCode: Int): String = "noor-alabad-$versionCode.apk"

    private fun cleanupStaleUpdateFiles(directory: File, keepFilename: String) {
        directory.listFiles()?.forEach { entry ->
            if (entry.isFile && entry.name != keepFilename) {
                if (entry.name.endsWith(".part") || entry.name.endsWith(".apk")) {
                    entry.delete()
                }
            }
        }
    }
}

private sealed interface ManifestJsonValue {
    data class Str(val value: String) : ManifestJsonValue
    data class Num(val value: Long) : ManifestJsonValue
    data class Bool(val value: Boolean) : ManifestJsonValue
    data object NullOrOther : ManifestJsonValue
}

private fun Map<String, ManifestJsonValue>.requireString(key: String): String =
    (this[key] as? ManifestJsonValue.Str)?.value
        ?: throw IllegalArgumentException("Missing string field: $key")

private fun Map<String, ManifestJsonValue>.optionalString(key: String): String =
    (this[key] as? ManifestJsonValue.Str)?.value ?: ""

private fun Map<String, ManifestJsonValue>.requireLong(key: String): Long =
    (this[key] as? ManifestJsonValue.Num)?.value
        ?: throw IllegalArgumentException("Missing integer field: $key")

private fun Map<String, ManifestJsonValue>.optionalLong(key: String, default: Long): Long =
    (this[key] as? ManifestJsonValue.Num)?.value ?: default

private fun Map<String, ManifestJsonValue>.optionalBoolean(key: String, default: Boolean): Boolean =
    (this[key] as? ManifestJsonValue.Bool)?.value ?: default

private fun parseFlatJsonObject(input: String): Map<String, ManifestJsonValue> {
    val parser = SimpleManifestJsonParser(input)
    return parser.parseRootObject()
}

private class SimpleManifestJsonParser(private val src: String) {
    private var pos = 0

    fun parseRootObject(): Map<String, ManifestJsonValue> {
        skipWhitespace()
        requireChar('{')
        val map = LinkedHashMap<String, ManifestJsonValue>()
        skipWhitespace()
        if (peek() == '}') {
            pos++
            return map
        }
        while (true) {
            skipWhitespace()
            val key = parseString()
            skipWhitespace()
            requireChar(':')
            skipWhitespace()
            val value = parseValue()
            map[key] = value
            skipWhitespace()
            when (peek()) {
                ',' -> pos++
                '}' -> {
                    pos++
                    break
                }
                else -> throw IllegalArgumentException("Malformed JSON object at index $pos")
            }
        }
        skipWhitespace()
        if (pos < src.length) {
            throw IllegalArgumentException("Unexpected trailing JSON content")
        }
        return map
    }

    private fun parseValue(): ManifestJsonValue {
        return when (val ch = peek()) {
            '"' -> ManifestJsonValue.Str(parseString())
            't', 'f' -> parseBoolean()
            'n' -> {
                consumeLiteral("null")
                ManifestJsonValue.NullOrOther
            }
            '{', '[' -> {
                skipComposite()
                ManifestJsonValue.NullOrOther
            }
            '-', in '0'..'9' -> parseNumber()
            else -> throw IllegalArgumentException("Unexpected JSON token '$ch' at index $pos")
        }
    }

    private fun parseString(): String {
        requireChar('"')
        val out = StringBuilder()
        while (pos < src.length) {
            val ch = src[pos++]
            when (ch) {
                '"' -> return out.toString()
                '\\' -> {
                    if (pos >= src.length) throw IllegalArgumentException("Unterminated escape")
                    when (val esc = src[pos++]) {
                        '"', '\\', '/' -> out.append(esc)
                        'b' -> out.append('\b')
                        'f' -> out.append('\u000C')
                        'n' -> out.append('\n')
                        'r' -> out.append('\r')
                        't' -> out.append('\t')
                        'u' -> {
                            if (pos + 4 > src.length) throw IllegalArgumentException("Invalid unicode escape")
                            val hex = src.substring(pos, pos + 4)
                            out.append(hex.toInt(16).toChar())
                            pos += 4
                        }
                        else -> throw IllegalArgumentException("Invalid escape '\\$esc'")
                    }
                }
                else -> out.append(ch)
            }
        }
        throw IllegalArgumentException("Unterminated string literal")
    }

    private fun parseBoolean(): ManifestJsonValue.Bool {
        return if (src.startsWith("true", pos)) {
            pos += 4
            ManifestJsonValue.Bool(true)
        } else if (src.startsWith("false", pos)) {
            pos += 5
            ManifestJsonValue.Bool(false)
        } else {
            throw IllegalArgumentException("Invalid boolean at index $pos")
        }
    }

    private fun parseNumber(): ManifestJsonValue {
        val start = pos
        if (peek() == '-') pos++
        while (pos < src.length && src[pos] in '0'..'9') pos++
        var isFloat = false
        if (pos < src.length && src[pos] == '.') {
            isFloat = true
            pos++
            while (pos < src.length && src[pos] in '0'..'9') pos++
        }
        if (pos < src.length && (src[pos] == 'e' || src[pos] == 'E')) {
            isFloat = true
            pos++
            if (pos < src.length && (src[pos] == '+' || src[pos] == '-')) pos++
            while (pos < src.length && src[pos] in '0'..'9') pos++
        }
        val raw = src.substring(start, pos)
        if (raw.isEmpty() || raw == "-") throw IllegalArgumentException("Invalid number at index $start")
        return if (isFloat) {
            ManifestJsonValue.NullOrOther
        } else {
            ManifestJsonValue.Num(raw.toLong())
        }
    }

    private fun skipComposite() {
        var depth = 0
        var inString = false
        while (pos < src.length) {
            val ch = src[pos++]
            if (inString) {
                if (ch == '\\') {
                    if (pos < src.length) pos++
                } else if (ch == '"') {
                    inString = false
                }
            } else {
                when (ch) {
                    '"' -> inString = true
                    '{', '[' -> depth++
                    '}', ']' -> {
                        depth--
                        if (depth == 0) return
                    }
                }
            }
        }
        throw IllegalArgumentException("Unterminated nested JSON value")
    }

    private fun consumeLiteral(literal: String) {
        if (!src.startsWith(literal, pos)) {
            throw IllegalArgumentException("Expected '$literal' at index $pos")
        }
        pos += literal.length
    }

    private fun skipWhitespace() {
        while (pos < src.length && src[pos].isWhitespace()) {
            pos++
        }
    }

    private fun requireChar(expected: Char) {
        if (pos >= src.length || src[pos] != expected) {
            throw IllegalArgumentException("Expected '$expected' at index $pos")
        }
        pos++
    }

    private fun peek(): Char {
        if (pos >= src.length) throw IllegalArgumentException("Unexpected end of JSON")
        return src[pos]
    }
}

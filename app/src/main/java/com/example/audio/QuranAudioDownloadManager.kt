package com.example.audio

import android.content.Context
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.withContext
import com.example.data.local.SakeenahSeedSurahs
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

data class QuranAudioDownloadProgress(
    val reciterId: String,
    val surahNumber: Int,
    val downloadedAyahs: Int,
    val totalAyahs: Int,
    val downloadedBytes: Long
) {
    val isComplete: Boolean
        get() = totalAyahs > 0 && downloadedAyahs == totalAyahs
}

class QuranAudioDownloadManager(context: Context) {
    private val appContext = context.applicationContext
    private val rootDirectory = File(appContext.filesDir, "quran_audio")

    fun getProgress(reciter: ReciterOption, surahNumber: Int): QuranAudioDownloadProgress {
        val surah = getSurah(surahNumber)
        var count = 0
        var bytes = 0L
        for (ayah in 1..surah.ayahCount) {
            val cached = findCachedAyahFile(reciter, surahNumber, ayah)
            if (cached != null) {
                count++
                bytes += cached.length()
            }
        }
        return QuranAudioDownloadProgress(
            reciterId = reciter.id,
            surahNumber = surahNumber,
            downloadedAyahs = count,
            totalAyahs = surah.ayahCount,
            downloadedBytes = bytes
        )
    }

    suspend fun downloadSurah(
        reciter: ReciterOption,
        surahNumber: Int,
        onProgress: (QuranAudioDownloadProgress) -> Unit
    ): QuranAudioDownloadProgress = withContext(Dispatchers.IO) {
        val surah = getSurah(surahNumber)
        val directory = surahDirectory(reciter, surahNumber)
        if (!directory.exists() && !directory.mkdirs()) {
            throw IOException("تعذر إنشاء مجلد حفظ التلاوات على الجهاز.")
        }

        val firstGlobalAyah = SakeenahSeedSurahs.all114Surahs
            .take(surahNumber - 1)
            .sumOf { it.ayahCount } + 1
        var count = 0
        var totalBytes = 0L

        for (ayahNumber in 1..surah.ayahCount) {
            currentCoroutineContext().ensureActive()

            val cached = findCachedAyahFile(reciter, surahNumber, ayahNumber)
            if (cached != null) {
                count++
                totalBytes += cached.length()
                onProgress(
                    QuranAudioDownloadProgress(
                        reciter.id, surahNumber, count, surah.ayahCount, totalBytes
                    )
                )
                continue
            }

            if (appContext.filesDir.usableSpace < MINIMUM_FREE_SPACE_BYTES) {
                throw IOException("مساحة التخزين المتاحة منخفضة؛ حرّر مساحة ثم أعد التنزيل.")
            }
            if (totalBytes >= MAX_SURAH_BYTES) {
                throw IOException("وصل تنزيل السورة إلى حد التخزين المسموح (512 ميغابايت).")
            }

            val globalAyahNumber = firstGlobalAyah + ayahNumber - 1
            val savedFile = downloadAyah(
                reciter = reciter,
                surahNumber = surahNumber,
                ayahNumber = ayahNumber,
                globalAyahNumber = globalAyahNumber
            )
            if (totalBytes + savedFile.length() > MAX_SURAH_BYTES) {
                savedFile.delete()
                throw IOException("تجاوز حجم السورة الحد المسموح (512 ميغابايت).")
            }
            count++
            totalBytes += savedFile.length()
            onProgress(
                QuranAudioDownloadProgress(
                    reciter.id, surahNumber, count, surah.ayahCount, totalBytes
                )
            )
        }

        QuranAudioDownloadProgress(
            reciterId = reciter.id,
            surahNumber = surahNumber,
            downloadedAyahs = count,
            totalAyahs = surah.ayahCount,
            downloadedBytes = totalBytes
        )
    }

    fun findCachedAyahFile(
        reciter: ReciterOption,
        surahNumber: Int,
        ayahNumber: Int
    ): File? {
        if (surahNumber !in 1..114) return null
        val surah = getSurah(surahNumber)
        if (ayahNumber !in 1..surah.ayahCount) return null
        val file = ayahFile(reciter, surahNumber, ayahNumber)
        return file.takeIf(::isValidMp3File)
    }

    fun deleteSurah(reciter: ReciterOption, surahNumber: Int) {
        require(surahNumber in 1..114)
        val directory = surahDirectory(reciter, surahNumber)
        if (directory.exists() && !directory.deleteRecursively()) {
            throw IOException("تعذر حذف ملفات التلاوة من الجهاز.")
        }
    }

    private suspend fun downloadAyah(
        reciter: ReciterOption,
        surahNumber: Int,
        ayahNumber: Int,
        globalAyahNumber: Int
    ): File {
        val destination = ayahFile(reciter, surahNumber, ayahNumber)
        val temporary = File(destination.parentFile, destination.name + ".part")
        val uri = URL(
            "https://cdn.islamic.network/quran/audio/128/${reciter.ayahCdnEdition}/$globalAyahNumber.mp3"
        )
        val connection = (uri.openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = CONNECT_TIMEOUT_MS
            readTimeout = READ_TIMEOUT_MS
            instanceFollowRedirects = true
            useCaches = false
            setRequestProperty("Accept", "audio/mpeg, audio/*;q=0.9")
            setRequestProperty("User-Agent", "Sakeenah-Android")
        }

        try {
            val responseCode = connection.responseCode
            if (connection.url.protocol != "https" || responseCode !in 200..299) {
                throw IOException("تعذر تنزيل الآية $ayahNumber (HTTP $responseCode).")
            }

            val contentType = connection.contentType?.lowercase()
            if (contentType != null &&
                (contentType.contains("text/html") || contentType.contains("application/json"))
            ) {
                throw IOException("مصدر التلاوة أعاد استجابة غير صوتية للآية $ayahNumber.")
            }

            val announcedLength = connection.contentLengthLong
            if (announcedLength > MAX_AYAH_BYTES) {
                throw IOException("حجم ملف الآية $ayahNumber أكبر من الحد المسموح.")
            }

            destination.parentFile?.let { parent ->
                if (!parent.exists() && !parent.mkdirs()) {
                    throw IOException("تعذر إنشاء مجلد التلاوة.")
                }
            }

            connection.inputStream.use { input ->
                FileOutputStream(temporary).use { output ->
                    val buffer = ByteArray(BUFFER_SIZE)
                    var totalBytes = 0L
                    while (true) {
                        currentCoroutineContext().ensureActive()
                        val read = input.read(buffer)
                        if (read < 0) break
                        if (read == 0) continue
                        totalBytes += read
                        if (totalBytes > MAX_AYAH_BYTES) {
                            throw IOException("تجاوز ملف الآية $ayahNumber الحد المسموح للحجم.")
                        }
                        output.write(buffer, 0, read)
                    }
                    output.fd.sync()
                }
            }

            if (!isValidMp3File(temporary)) {
                throw IOException("ملف الآية $ayahNumber غير صالح أو ليس بصيغة MP3.")
            }
            if (destination.exists() && !destination.delete()) {
                throw IOException("تعذر استبدال ملف التلاوة الموجود.")
            }
            if (!temporary.renameTo(destination)) {
                throw IOException("تعذر حفظ ملف التلاوة بعد اكتمال التنزيل.")
            }
            return destination
        } finally {
            connection.disconnect()
            if (temporary.exists()) temporary.delete()
        }
    }

    private fun getSurah(surahNumber: Int) =
        SakeenahSeedSurahs.all114Surahs.getOrNull(surahNumber - 1)
            ?.takeIf { it.number == surahNumber && it.ayahCount in 1..286 }
            ?: throw IllegalArgumentException("Invalid Quran surah number.")

    private fun ayahFile(
        reciter: ReciterOption,
        surahNumber: Int,
        ayahNumber: Int
    ): File {
        val directory = File(
            File(rootDirectory, reciter.id),
            surahNumber.toString().padStart(3, '0')
        )
        return File(directory, ayahNumber.toString().padStart(3, '0') + ".mp3")
    }

    private fun surahDirectory(reciter: ReciterOption, surahNumber: Int): File =
        ayahFile(reciter, surahNumber, 1).parentFile
            ?: throw IOException("Invalid Quran audio directory.")

    private companion object {
        const val CONNECT_TIMEOUT_MS = 15_000
        const val READ_TIMEOUT_MS = 30_000
        const val BUFFER_SIZE = 64 * 1024
        const val MINIMUM_FREE_SPACE_BYTES = 128L * 1024L * 1024L
        const val MAX_AYAH_BYTES = 32L * 1024L * 1024L
        const val MAX_SURAH_BYTES = 512L * 1024L * 1024L
    }
}

internal fun isValidMp3File(file: File): Boolean {
    if (!file.isFile || file.length() < 1_024L) return false
    return try {
        file.inputStream().buffered().use { input ->
            val header = ByteArray(3)
            if (input.read(header) != header.size) {
                false
            } else {
                val hasId3Tag = header[0] == 0x49.toByte() &&
                    header[1] == 0x44.toByte() &&
                    header[2] == 0x33.toByte()
                val hasMpegFrame = header[0] == 0xFF.toByte() &&
                    (header[1].toInt() and 0xE0) == 0xE0
                hasId3Tag || hasMpegFrame
            }
        }
    } catch (_: IOException) {
        false
    }
}

package com.example.audio

import com.example.data.local.SakeenahSeedSurahs

/**
 * Builds the one trusted CDN URL for a valid reciter/ayah pair.
 * The native bridge compares caller-provided URLs to this canonical value.
 */
internal object QuranAudioRequestPolicy {
    fun expectedUrl(
        reciter: ReciterOption,
        surahNumber: Int,
        ayahNumber: Int
    ): String? {
        val surah = SakeenahSeedSurahs.all114Surahs
            .getOrNull(surahNumber - 1)
            ?.takeIf { it.number == surahNumber && it.ayahCount in 1..286 }
            ?: return null
        if (ayahNumber !in 1..surah.ayahCount) return null

        val globalAyahNumber = SakeenahSeedSurahs.all114Surahs
            .take(surahNumber - 1)
            .sumOf { it.ayahCount } + ayahNumber
        return "https://cdn.islamic.network/quran/audio/128/${reciter.ayahCdnEdition}/$globalAyahNumber.mp3"
    }
    /**
     * Returns the canonical URL queue only when the Flutter payload describes the
     * complete surah in the expected ayah/global-number order. This prevents a
     * truncated or re-ordered queue from silently playing as a full surah.
     */
    fun expectedSurahQueue(
        reciter: ReciterOption,
        surahNumber: Int,
        requestedAyahNumbers: List<Int>,
        requestedGlobalAyahNumbers: List<Int>
    ): List<Pair<Int, String>>? {
        val surah = SakeenahSeedSurahs.all114Surahs
            .getOrNull(surahNumber - 1)
            ?.takeIf { it.number == surahNumber && it.ayahCount in 1..286 }
            ?: return null

        val expectedAyahNumbers = (1..surah.ayahCount).toList()
        if (requestedAyahNumbers != expectedAyahNumbers) return null

        val urls = expectedAyahNumbers.map { ayahNumber ->
            expectedUrl(reciter, surahNumber, ayahNumber) ?: return null
        }
        val expectedGlobalAyahNumbers = urls.map { url ->
            url.substringAfterLast('/').removeSuffix(".mp3").toIntOrNull() ?: return null
        }
        if (requestedGlobalAyahNumbers != expectedGlobalAyahNumbers) return null

        return expectedAyahNumbers.zip(urls)
    }

}

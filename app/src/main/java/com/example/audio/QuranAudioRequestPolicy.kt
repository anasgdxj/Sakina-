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
}

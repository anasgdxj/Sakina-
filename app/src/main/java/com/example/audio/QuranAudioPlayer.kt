package com.example.audio

import android.media.AudioAttributes
import android.media.MediaPlayer
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

enum class ReciterOption(
    val id: String,
    val arabicName: String,
    val englishName: String,
    val ayahCdnEdition: String
) {
    ALAFASY("ar.alafasy", "مشاري راشد العفاسي", "Mishary Rashid Alafasy", "ar.alafasy"),
    ABDUL_BASIT("ar.abdulbasitmurattal", "عبد الباسط عبد الصمد", "Abdul Basit (Murattal)", "ar.abdulbasitmurattal"),
    HUSARY("ar.husary", "محمود خليل الحصري", "Mahmoud Khalil Al-Husary", "ar.husary"),
    MINSHAWI("ar.minshawi", "محمد صديق المنشاوي", "Muhammad Siddiq Al-Minshawi", "ar.minshawi")
}

data class AudioPlaybackState(
    val activeSurahNumber: Int = 0,
    val activeAyahNumber: Int = 0,
    val isPlaying: Boolean = false,
    val isBuffering: Boolean = false,
    val repeatTarget: Int = 1,
    val currentRepeatIteration: Int = 1,
    val reciter: ReciterOption = ReciterOption.ALAFASY,
    val errorMessage: String? = null
)

class QuranAudioPlayer {
    private var mediaPlayer: MediaPlayer? = null

    private val _state = MutableStateFlow(AudioPlaybackState())
    val state: StateFlow<AudioPlaybackState> = _state.asStateFlow()

    private var currentQueue: List<Pair<Int, String>> = emptyList() // (ayahNumber, url)
    private var currentIndex: Int = 0

    fun setReciter(reciter: ReciterOption) {
        _state.value = _state.value.copy(reciter = reciter)
    }

    fun setRepeatTarget(repeatCount: Int) {
        _state.value = _state.value.copy(repeatTarget = repeatCount.coerceIn(1, 20))
    }

    fun playAyah(surahNumber: Int, ayahNumber: Int, audioUrl: String) {
        currentQueue = listOf(ayahNumber to audioUrl)
        currentIndex = 0
        startItem(surahNumber, ayahNumber, audioUrl, repeatIteration = 1)
    }

    fun playQueueFrom(surahNumber: Int, queue: List<Pair<Int, String>>, startIndex: Int) {
        if (queue.isEmpty() || startIndex !in queue.indices) return
        currentQueue = queue
        currentIndex = startIndex
        val (ayahNum, url) = queue[startIndex]
        startItem(surahNumber, ayahNum, url, repeatIteration = 1)
    }

    private fun startItem(surahNumber: Int, ayahNumber: Int, audioUrl: String, repeatIteration: Int) {
        releasePlayer()
        _state.value = _state.value.copy(
            activeSurahNumber = surahNumber,
            activeAyahNumber = ayahNumber,
            isPlaying = false,
            isBuffering = true,
            currentRepeatIteration = repeatIteration,
            errorMessage = null
        )

        try {
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .build()
                )
                setDataSource(audioUrl)
                setOnPreparedListener { player ->
                    _state.value = _state.value.copy(isBuffering = false, isPlaying = true)
                    player.start()
                }
                setOnCompletionListener {
                    val s = _state.value
                    if (s.currentRepeatIteration < s.repeatTarget) {
                        startItem(surahNumber, ayahNumber, audioUrl, s.currentRepeatIteration + 1)
                    } else if (currentIndex + 1 < currentQueue.size) {
                        currentIndex += 1
                        val (nextAyah, nextUrl) = currentQueue[currentIndex]
                        startItem(surahNumber, nextAyah, nextUrl, repeatIteration = 1)
                    } else {
                        _state.value = _state.value.copy(isPlaying = false, isBuffering = false)
                    }
                }
                setOnErrorListener { _, what, extra ->
                    _state.value = _state.value.copy(
                        isPlaying = false,
                        isBuffering = false,
                        errorMessage = "Audio playback unavailable ($what/$extra)"
                    )
                    true
                }
                prepareAsync()
            }
            mediaPlayer = mp
        } catch (e: Exception) {
            _state.value = _state.value.copy(
                isPlaying = false,
                isBuffering = false,
                errorMessage = e.localizedMessage ?: "Audio error"
            )
        }
    }

    fun togglePlayPause() {
        val mp = mediaPlayer ?: return
        if (mp.isPlaying) {
            mp.pause()
            _state.value = _state.value.copy(isPlaying = false)
        } else {
            mp.start()
            _state.value = _state.value.copy(isPlaying = true)
        }
    }

    fun stop() {
        releasePlayer()
        _state.value = _state.value.copy(
            activeSurahNumber = 0,
            activeAyahNumber = 0,
            isPlaying = false,
            isBuffering = false,
            currentRepeatIteration = 1,
            errorMessage = null
        )
    }

    private fun releasePlayer() {
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
    }
}

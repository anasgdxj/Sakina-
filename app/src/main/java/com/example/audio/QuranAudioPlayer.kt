package com.example.audio

import android.content.Context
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

class QuranAudioPlayer(context: Context) {
    private val appContext = context.applicationContext
    private var mediaPlayer: MediaPlayer? = null

    private val _state = MutableStateFlow(AudioPlaybackState())
    val state: StateFlow<AudioPlaybackState> = _state.asStateFlow()

    private var currentQueue: List<Pair<Int, String>> = emptyList()
    private var currentIndex: Int = 0

    init {
        QuranAudioPlaybackBridge.transport = object : QuranAudioTransport {
            override fun togglePlayPause() = this@QuranAudioPlayer.togglePlayPause()
            override fun pause() = this@QuranAudioPlayer.pause()
            override fun next() = this@QuranAudioPlayer.skipToNext()
            override fun previous() = this@QuranAudioPlayer.skipToPrevious()
            override fun stop() = this@QuranAudioPlayer.stop()
        }
    }

    fun setReciter(reciter: ReciterOption) {
        publish(_state.value.copy(reciter = reciter))
    }

    fun setRepeatTarget(repeatCount: Int) {
        publish(_state.value.copy(repeatTarget = repeatCount.coerceIn(1, 20)))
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

    private fun startItem(
        surahNumber: Int,
        ayahNumber: Int,
        audioUrl: String,
        repeatIteration: Int
    ) {
        releasePlayer()
        publish(
            _state.value.copy(
                activeSurahNumber = surahNumber,
                activeAyahNumber = ayahNumber,
                isPlaying = false,
                isBuffering = true,
                currentRepeatIteration = repeatIteration,
                errorMessage = null
            )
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
                    publish(_state.value.copy(isBuffering = false, isPlaying = true))
                    player.start()
                }
                setOnCompletionListener {
                    val current = _state.value
                    if (current.currentRepeatIteration < current.repeatTarget) {
                        startItem(surahNumber, ayahNumber, audioUrl, current.currentRepeatIteration + 1)
                    } else if (currentIndex + 1 < currentQueue.size) {
                        currentIndex += 1
                        val (nextAyah, nextUrl) = currentQueue[currentIndex]
                        startItem(surahNumber, nextAyah, nextUrl, repeatIteration = 1)
                    } else {
                        currentQueue = emptyList()
                        currentIndex = 0
                        publish(
                            AudioPlaybackState(
                                reciter = current.reciter,
                                repeatTarget = current.repeatTarget
                            )
                        )
                    }
                }
                setOnErrorListener { _, what, extra ->
                    publish(
                        _state.value.copy(
                            isPlaying = false,
                            isBuffering = false,
                            errorMessage = "Audio playback unavailable ($what/$extra)"
                        )
                    )
                    true
                }
                prepareAsync()
            }
            mediaPlayer = mp
        } catch (e: Exception) {
            publish(
                _state.value.copy(
                    isPlaying = false,
                    isBuffering = false,
                    errorMessage = e.localizedMessage ?: "Audio error"
                )
            )
        }
    }

    fun togglePlayPause() {
        val player = mediaPlayer ?: return
        try {
            if (player.isPlaying) {
                player.pause()
                publish(_state.value.copy(isPlaying = false, isBuffering = false))
            } else {
                if (_state.value.isBuffering) return
                player.start()
                publish(_state.value.copy(isPlaying = true, isBuffering = false))
            }
        } catch (e: Exception) {
            publish(_state.value.copy(errorMessage = e.localizedMessage ?: "Audio control error"))
        }
    }

    fun pause() {
        val player = mediaPlayer ?: return
        try {
            if (player.isPlaying) {
                player.pause()
                publish(_state.value.copy(isPlaying = false, isBuffering = false))
            }
        } catch (e: Exception) {
            publish(_state.value.copy(errorMessage = e.localizedMessage ?: "Audio pause failed"))
        }
    }

    fun skipToNext() {
        if (currentIndex + 1 !in currentQueue.indices) return
        currentIndex += 1
        val current = _state.value
        val (nextAyah, nextUrl) = currentQueue[currentIndex]
        startItem(current.activeSurahNumber, nextAyah, nextUrl, repeatIteration = 1)
    }

    fun skipToPrevious() {
        if (currentQueue.isEmpty()) return
        if (currentIndex > 0) currentIndex -= 1
        val current = _state.value
        val (previousAyah, previousUrl) = currentQueue[currentIndex]
        startItem(current.activeSurahNumber, previousAyah, previousUrl, repeatIteration = 1)
    }

    fun stop() {
        releasePlayer()
        currentQueue = emptyList()
        currentIndex = 0
        publish(AudioPlaybackState(reciter = _state.value.reciter))
    }

    private fun publish(next: AudioPlaybackState) {
        _state.value = next
        QuranAudioPlaybackBridge.publish(appContext, next)
    }

    private fun releasePlayer() {
        val oldPlayer = mediaPlayer ?: return
        mediaPlayer = null
        runCatching {
            oldPlayer.setOnPreparedListener(null)
            oldPlayer.setOnCompletionListener(null)
            oldPlayer.setOnErrorListener(null)
            if (oldPlayer.isPlaying) oldPlayer.stop()
        }
        runCatching { oldPlayer.release() }
    }
}

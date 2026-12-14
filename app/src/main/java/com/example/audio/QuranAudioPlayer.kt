package com.example.audio

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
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
    private val audioManager = appContext.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
    private var mediaPlayer: MediaPlayer? = null
    private var audioFocusRequest: AudioFocusRequest? = null
    private var hasAudioFocus = false
    private var pausedByTransientFocus = false

    private val _state = MutableStateFlow(AudioPlaybackState())
    val state: StateFlow<AudioPlaybackState> = _state.asStateFlow()

    private var currentQueue: List<Pair<Int, String>> = emptyList()
    private var currentIndex: Int = 0

    private val focusChangeListener = AudioManager.OnAudioFocusChangeListener { change ->
        when (change) {
            AudioManager.AUDIOFOCUS_LOSS -> {
                pausedByTransientFocus = false
                hasAudioFocus = false
                pausePlayerInternally()
                abandonAudioFocus()
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> {
                pausedByTransientFocus = _state.value.isPlaying || _state.value.isBuffering
                hasAudioFocus = false
                pausePlayerInternally()
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> {
                runCatching { mediaPlayer?.setVolume(0.25f, 0.25f) }
            }
            AudioManager.AUDIOFOCUS_GAIN -> {
                hasAudioFocus = true
                runCatching { mediaPlayer?.setVolume(1.0f, 1.0f) }
                if (pausedByTransientFocus) {
                    pausedByTransientFocus = false
                    resumePlayerInternally()
                }
            }
        }
    }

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

    private fun startItem(surahNumber: Int, ayahNumber: Int, audioUrl: String, repeatIteration: Int) {
        releasePlayer(abandonFocus = false)
        if (!requestAudioFocus()) {
            publish(
                _state.value.copy(
                    activeSurahNumber = surahNumber,
                    activeAyahNumber = ayahNumber,
                    isPlaying = false,
                    isBuffering = false,
                    errorMessage = "Audio focus is currently unavailable."
                )
            )
            return
        }

        pausedByTransientFocus = false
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
                    if (audioManager != null && !hasAudioFocus) {
                        pausedByTransientFocus = true
                        publish(_state.value.copy(isBuffering = false, isPlaying = false))
                    } else {
                        player.start()
                        publish(_state.value.copy(isBuffering = false, isPlaying = true))
                    }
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
                        abandonAudioFocus()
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
                    abandonAudioFocus()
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
            abandonAudioFocus()
        }
    }

    fun togglePlayPause() {
        val player = mediaPlayer ?: return
        if (_state.value.isBuffering) return
        if (runCatching { player.isPlaying }.getOrDefault(false)) {
            pause()
        } else if (requestAudioFocus()) {
            pausedByTransientFocus = false
            resumePlayerInternally()
        } else {
            publish(_state.value.copy(errorMessage = "Audio focus is currently unavailable."))
        }
    }

    fun pause() {
        pausedByTransientFocus = false
        pausePlayerInternally()
        abandonAudioFocus()
    }

    private fun pausePlayerInternally() {
        val player = mediaPlayer ?: return
        if (runCatching { player.isPlaying }.getOrDefault(false)) {
            runCatching { player.pause() }
            publish(_state.value.copy(isPlaying = false, isBuffering = false))
        }
    }

    private fun resumePlayerInternally() {
        val player = mediaPlayer ?: return
        if (_state.value.isBuffering) return
        runCatching {
            if (!player.isPlaying) player.start()
            publish(_state.value.copy(isPlaying = true, isBuffering = false, errorMessage = null))
        }.onFailure { error ->
            publish(_state.value.copy(isPlaying = false, isBuffering = false, errorMessage = error.localizedMessage ?: "Audio resume failed"))
            abandonAudioFocus()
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
        pausedByTransientFocus = false
        releasePlayer()
        currentQueue = emptyList()
        currentIndex = 0
        publish(AudioPlaybackState(reciter = _state.value.reciter))
    }

    private fun requestAudioFocus(): Boolean {
        val manager = audioManager ?: return true
        if (hasAudioFocus) return true
        val result = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = audioFocusRequest ?: AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .build()
                )
                // Do not accept delayed focus: start playback only after an immediate grant.
                .setAcceptsDelayedFocusGain(false)
                .setOnAudioFocusChangeListener(focusChangeListener)
                .build()
                .also { audioFocusRequest = it }
            manager.requestAudioFocus(request)
        } else {
            @Suppress("DEPRECATION")
            manager.requestAudioFocus(
                focusChangeListener,
                AudioManager.STREAM_MUSIC,
                AudioManager.AUDIOFOCUS_GAIN
            )
        }
        hasAudioFocus = result == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        return hasAudioFocus
    }

    private fun abandonAudioFocus() {
        val manager = audioManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioFocusRequest?.let { request ->
                runCatching { manager.abandonAudioFocusRequest(request) }
            }
            audioFocusRequest = null
        } else {
            @Suppress("DEPRECATION")
            runCatching { manager.abandonAudioFocus(focusChangeListener) }
        }
        hasAudioFocus = false
    }

    fun reportError(message: String) {
        publish(
            _state.value.copy(
                isPlaying = false,
                isBuffering = false,
                errorMessage = message.take(300)
            )
        )
    }

    private fun publish(next: AudioPlaybackState) {
        _state.value = next
        QuranAudioPlaybackBridge.publish(appContext, next)
    }

    private fun releasePlayer(abandonFocus: Boolean = true) {
        val oldPlayer = mediaPlayer
        mediaPlayer = null
        if (oldPlayer != null) {
            runCatching {
                oldPlayer.setOnPreparedListener(null)
                oldPlayer.setOnCompletionListener(null)
                oldPlayer.setOnErrorListener(null)
                if (oldPlayer.isPlaying) oldPlayer.stop()
            }
            runCatching { oldPlayer.release() }
        }
        if (abandonFocus) abandonAudioFocus()
    }
}

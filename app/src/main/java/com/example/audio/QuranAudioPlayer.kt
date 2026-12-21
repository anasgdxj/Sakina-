package com.example.audio

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.util.Log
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
    MINSHAWI("ar.minshawi", "محمد صديق المنشاوي", "Muhammad Siddiq Al-Minshawi", "ar.minshawi");

    companion object {
        private const val TAG = "QuranAudioPlayer"

        fun fromId(id: String?): ReciterOption =
            entries.firstOrNull { it.id == id } ?: ALAFASY
    }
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

class QuranAudioPlayer(
    private val appContext: Context? = null
) {
    private var mediaPlayer: MediaPlayer? = null

    private val _state = MutableStateFlow(AudioPlaybackState())
    val state: StateFlow<AudioPlaybackState> = _state.asStateFlow()

    private var currentQueue: List<Pair<Int, String>> = emptyList() // (ayahNumber, url)
    private var currentIndex: Int = 0
    private var pausedByTransientFocus: Boolean = false
    private var audioFocusRequest: AudioFocusRequest? = null
    private var noisyReceiverRegistered: Boolean = false

    private val audioManager: AudioManager?
        get() = appContext?.getSystemService(Context.AUDIO_SERVICE) as? AudioManager

    private val noisyReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
                pauseIfPlaying()
            }
        }
    }

    private val focusChangeListener = AudioManager.OnAudioFocusChangeListener { focusChange ->
        when (focusChange) {
            AudioManager.AUDIOFOCUS_LOSS -> {
                pausedByTransientFocus = false
                pauseIfPlaying()
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> {
                if (runCatching { mediaPlayer?.isPlaying == true }.getOrDefault(false)) {
                    pausedByTransientFocus = true
                    pauseIfPlaying()
                }
            }
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT_CAN_DUCK -> {
                runCatching { mediaPlayer?.setVolume(0.30f, 0.30f) }
            }
            AudioManager.AUDIOFOCUS_GAIN -> {
                runCatching { mediaPlayer?.setVolume(1.0f, 1.0f) }
                if (pausedByTransientFocus) {
                    pausedByTransientFocus = false
                    resumeIfPrepared()
                }
            }
        }
    }

    init {
        if (appContext != null) {
            QuranPlaybackService.activeToggleHandler = { togglePlayPause() }
            QuranPlaybackService.activeStopHandler = { stop() }
        }
    }

    fun setReciter(reciter: ReciterOption) {
        _state.value = _state.value.copy(reciter = reciter)
    }

    fun setRepeatTarget(repeatCount: Int) {
        _state.value = _state.value.copy(repeatTarget = repeatCount.coerceIn(1, 20))
    }

    fun reportError(message: String) {
        _state.value = _state.value.copy(
            isPlaying = false,
            isBuffering = false,
            errorMessage = message
        )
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
        pausedByTransientFocus = false

        if (!requestAudioFocus()) {
            _state.value = _state.value.copy(
                activeSurahNumber = surahNumber,
                activeAyahNumber = ayahNumber,
                isPlaying = false,
                isBuffering = false,
                errorMessage = "Audio focus is busy with another app"
            )
            return
        }

        registerNoisyReceiver()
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
                    runCatching {
                        player.start()
                        _state.value = _state.value.copy(isBuffering = false, isPlaying = true)
                        syncForegroundService(isPlaying = true)
                    }.onFailure { error ->
                        failPlayback("MediaPlayer.start", error)
                    }
                }
                setOnCompletionListener {
                    runCatching {
                        val s = _state.value
                        if (s.currentRepeatIteration < s.repeatTarget) {
                            startItem(surahNumber, ayahNumber, audioUrl, s.currentRepeatIteration + 1)
                        } else if (currentIndex + 1 < currentQueue.size) {
                            currentIndex += 1
                            val (nextAyah, nextUrl) = currentQueue[currentIndex]
                            startItem(surahNumber, nextAyah, nextUrl, repeatIteration = 1)
                        } else {
                            _state.value = _state.value.copy(isPlaying = false, isBuffering = false)
                            abandonAudioFocus()
                            unregisterNoisyReceiver()
                            appContext?.let { QuranPlaybackService.stopService(it) }
                        }
                    }.onFailure { error ->
                        failPlayback("MediaPlayer.onCompletion", error)
                    }
                }
                setOnErrorListener { _, what, extra ->
                    failPlayback("MediaPlayer.onError($what/$extra)", IllegalStateException("Audio playback unavailable"))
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
            abandonAudioFocus()
            unregisterNoisyReceiver()
        }
    }

    fun togglePlayPause() {
        val mp = mediaPlayer ?: return
        val currentlyPlaying = runCatching { mp.isPlaying }.getOrElse { error ->
            failPlayback("MediaPlayer.isPlaying", error)
            return
        }
        if (currentlyPlaying) {
            pauseIfPlaying()
        } else if (requestAudioFocus()) {
            resumeIfPrepared()
        }
    }

    private fun pauseIfPlaying() {
        val mp = mediaPlayer ?: return
        if (runCatching { mp.isPlaying }.getOrDefault(false)) {
            runCatching { mp.pause() }
            _state.value = _state.value.copy(isPlaying = false)
            syncForegroundService(isPlaying = false)
        }
    }

    private fun resumeIfPrepared() {
        val mp = mediaPlayer ?: return
        runCatching {
            mp.start()
            _state.value = _state.value.copy(isPlaying = true)
            syncForegroundService(isPlaying = true)
        }
    }

    fun stop() {
        pausedByTransientFocus = false
        releasePlayer(abandonFocus = true)
        appContext?.let { QuranPlaybackService.stopService(it) }
        _state.value = _state.value.copy(
            activeSurahNumber = 0,
            activeAyahNumber = 0,
            isPlaying = false,
            isBuffering = false,
            currentRepeatIteration = 1,
            errorMessage = null
        )
    }

    private fun syncForegroundService(isPlaying: Boolean) {
        val ctx = appContext ?: return
        val s = _state.value
        if (s.activeSurahNumber == 0) return
        val title = "سورة ${s.activeSurahNumber} • آية ${s.activeAyahNumber}"
        val subtitle = "${s.reciter.arabicName} (${s.currentRepeatIteration}/${s.repeatTarget})"
        runCatching {
            QuranPlaybackService.syncNotification(ctx, title, subtitle, isPlaying)
        }.onFailure { error ->
            Log.e("QuranAudioPlayer", "Unable to synchronize Quran playback notification", error)
        }
    }

    private fun failPlayback(stage: String, error: Throwable) {
        Log.e("QuranAudioPlayer", "Quran playback failed during $stage", error)
        releasePlayer(abandonFocus = true)
        appContext?.let { QuranPlaybackService.stopService(it) }
        _state.value = _state.value.copy(
            isPlaying = false,
            isBuffering = false,
            errorMessage = error.localizedMessage ?: "تعذر تشغيل التلاوة"
        )
    }

    private fun requestAudioFocus(): Boolean {
        val am = audioManager ?: return true
        return runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .build()
                    )
                    .setAcceptsDelayedFocusGain(true)
                    .setOnAudioFocusChangeListener(focusChangeListener)
                    .build()
                audioFocusRequest = req
                am.requestAudioFocus(req) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            } else {
                @Suppress("DEPRECATION")
                am.requestAudioFocus(
                    focusChangeListener,
                    AudioManager.STREAM_MUSIC,
                    AudioManager.AUDIOFOCUS_GAIN
                ) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            }
        }.getOrElse { error ->
            Log.e("QuranAudioPlayer", "Unable to request audio focus", error)
            _state.value = _state.value.copy(
                isPlaying = false,
                isBuffering = false,
                errorMessage = error.localizedMessage ?: "تعذر الحصول على أولوية الصوت"
            )
            false
        }
    }

    private fun abandonAudioFocus() {
        val am = audioManager ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audioFocusRequest?.let { runCatching { am.abandonAudioFocusRequest(it) } }
            audioFocusRequest = null
        } else {
            @Suppress("DEPRECATION")
            runCatching { am.abandonAudioFocus(focusChangeListener) }
        }
    }

    private fun registerNoisyReceiver() {
        val ctx = appContext ?: return
        if (noisyReceiverRegistered) return
        runCatching {
            val filter = IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                ctx.registerReceiver(noisyReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                ctx.registerReceiver(noisyReceiver, filter)
            }
            noisyReceiverRegistered = true
        }
    }

    private fun unregisterNoisyReceiver() {
        val ctx = appContext ?: return
        if (!noisyReceiverRegistered) return
        runCatching { ctx.unregisterReceiver(noisyReceiver) }
        noisyReceiverRegistered = false
    }

    private fun releasePlayer(abandonFocus: Boolean = true) {
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null
        if (abandonFocus) {
            abandonAudioFocus()
            unregisterNoisyReceiver()
        }
    }
}

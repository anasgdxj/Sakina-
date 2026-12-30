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
import android.os.SystemClock
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import java.util.concurrent.atomic.AtomicLong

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
    val errorMessage: String? = null,
    val recitationTimerMode: String = RecitationTimerMode.OFF.name,
    val recitationTimerDurationMinutes: Int? = null,
    val recitationTimerDeadlineElapsedMs: Long? = null,
    val recitationTimerSurahNumber: Int? = null,
    val recitationTimerFinalAyahNumber: Int? = null
)

class QuranAudioPlayer(
    private val appContext: Context? = null
) {
    private var mediaPlayer: MediaPlayer? = null
    private val playbackGeneration = AtomicLong(0L)

    private val _state = MutableStateFlow(AudioPlaybackState())
    val state: StateFlow<AudioPlaybackState> = _state.asStateFlow()

    private var currentQueue: List<Pair<Int, String>> = emptyList() // (ayahNumber, url)
    private var currentIndex: Int = 0
    private var currentQueueIsFullSurah: Boolean = false
    private var recitationTimerPlan: RecitationTimerPlan = RecitationTimerPlan.OFF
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
            QuranPlaybackService.activeServiceErrorHandler = { error ->
                reportServiceWarning(
                    error.localizedMessage?.takeIf { it.isNotBlank() }
                        ?: "Background playback notification could not be started"
                )
            }
        }
    }

    fun setReciter(reciter: ReciterOption) {
        _state.value = _state.value.copy(reciter = reciter)
    }

    fun setRepeatTarget(repeatCount: Int) {
        _state.value = _state.value.copy(repeatTarget = repeatCount.coerceIn(1, 20))
    }

    fun setStopAfterDuration(durationMinutes: Int): RecitationTimerPlan {
        val plan = RecitationTimerPolicy.afterDuration(
            durationMinutes = durationMinutes,
            nowElapsedRealtimeMs = SystemClock.elapsedRealtime()
        )
        recitationTimerPlan = plan
        appContext?.let { context ->
            QuranPlaybackService.scheduleStopAfterDuration(context, durationMinutes)
        }
        publishRecitationTimerState()
        return plan
    }

    fun setStopAtSurahEnd(): RecitationTimerPlan? {
        val activeSurah = _state.value.activeSurahNumber
        val finalAyah = currentQueue.lastOrNull()?.first
        if (!currentQueueIsFullSurah || activeSurah !in 1..114 || finalAyah == null || finalAyah <= 0) {
            return null
        }
        appContext?.let { context -> QuranPlaybackService.cancelStopTimer(context) }
        recitationTimerPlan = RecitationTimerPolicy.atSurahEnd(activeSurah, finalAyah)
        publishRecitationTimerState()
        return recitationTimerPlan
    }

    fun cancelRecitationTimer() {
        appContext?.let(QuranPlaybackService::cancelStopTimer)
        recitationTimerPlan = RecitationTimerPlan.OFF
        publishRecitationTimerState()
    }

    private fun publishRecitationTimerState() {
        val timer = recitationTimerPlan
        _state.value = _state.value.copy(
            recitationTimerMode = timer.mode.name,
            recitationTimerDurationMinutes = timer.durationMinutes,
            recitationTimerDeadlineElapsedMs = timer.deadlineElapsedRealtimeMs,
            recitationTimerSurahNumber = timer.targetSurahNumber,
            recitationTimerFinalAyahNumber = timer.targetFinalAyahNumber
        )
    }

    fun reportError(message: String) {
        _state.value = _state.value.copy(
            isPlaying = false,
            isBuffering = false,
            errorMessage = message
        )
    }

    fun reportServiceWarning(message: String) {
        _state.value = _state.value.copy(errorMessage = message)
    }

    fun playAyah(surahNumber: Int, ayahNumber: Int, audioUrl: String) {
        currentQueue = listOf(ayahNumber to audioUrl)
        currentIndex = 0
        currentQueueIsFullSurah = false
        startItem(surahNumber, ayahNumber, audioUrl, repeatIteration = 1)
    }

    fun playQueueFrom(surahNumber: Int, queue: List<Pair<Int, String>>, startIndex: Int) {
        if (queue.isEmpty() || startIndex !in queue.indices) return
        currentQueue = queue
        currentIndex = startIndex
        currentQueueIsFullSurah = true
        val (ayahNum, url) = queue[startIndex]
        startItem(surahNumber, ayahNum, url, repeatIteration = 1)
    }

    private fun startItem(surahNumber: Int, ayahNumber: Int, audioUrl: String, repeatIteration: Int) {
        if (recitationTimerPlan.mode == RecitationTimerMode.SURAH_END &&
            (!currentQueueIsFullSurah || recitationTimerPlan.targetSurahNumber != surahNumber)
        ) {
            cancelRecitationTimer()
        }
        val generation = playbackGeneration.incrementAndGet()
        releasePlayer(abandonFocus = false)
        pausedByTransientFocus = false

        val focusGranted = try {
            requestAudioFocus()
        } catch (error: Exception) {
            failPlayback(error, "Unable to acquire audio focus", generation)
            return
        }
        if (!focusGranted) {
            abandonAudioFocus()
            unregisterNoisyReceiver()
            currentQueue = emptyList()
            currentIndex = 0
            currentQueueIsFullSurah = false
            appContext?.let { context ->
                runCatching { QuranPlaybackService.stopService(context) }
            }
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

        val mp = try {
            MediaPlayer()
        } catch (error: Exception) {
            failPlayback(error, "Unable to initialize audio", generation)
            return
        }
        mediaPlayer = mp

        try {
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .build()
            )
            mp.setDataSource(audioUrl)

            mp.setOnPreparedListener { preparedPlayer ->
                if (!isCurrentPlayer(preparedPlayer, generation)) {
                    releaseStalePlayer(preparedPlayer)
                } else {
                    runCatching {
                        preparedPlayer.start()
                        _state.value = _state.value.copy(isBuffering = false, isPlaying = true)
                        syncForegroundService(isPlaying = true)
                    }.onFailure { error ->
                        failPlayback(error, "Unable to start audio", generation, preparedPlayer)
                    }
                }
            }

            mp.setOnCompletionListener { completedPlayer ->
                if (!isCurrentPlayer(completedPlayer, generation)) {
                    return@setOnCompletionListener
                }
                runCatching {
                    val s = _state.value
                    val timerExpired = RecitationTimerPolicy.isDurationExpired(
                        recitationTimerPlan,
                        SystemClock.elapsedRealtime()
                    )
                    val timerReachedSurahEnd = RecitationTimerPolicy.shouldStopAfterAyahCompletion(
                        plan = recitationTimerPlan,
                        completedSurahNumber = surahNumber,
                        completedAyahNumber = ayahNumber,
                        completedRepeatIteration = s.currentRepeatIteration,
                        repeatTarget = s.repeatTarget
                    )
                    when {
                        timerExpired || timerReachedSurahEnd -> stop()
                        s.currentRepeatIteration < s.repeatTarget -> {
                            startItem(surahNumber, ayahNumber, audioUrl, s.currentRepeatIteration + 1)
                        }
                        currentIndex + 1 < currentQueue.size -> {
                            currentIndex += 1
                            val (nextAyah, nextUrl) = currentQueue[currentIndex]
                            startItem(surahNumber, nextAyah, nextUrl, repeatIteration = 1)
                        }
                        else -> {
                            playbackGeneration.incrementAndGet()
                            cancelRecitationTimer()
                            releasePlayer(abandonFocus = false)
                            currentQueue = emptyList()
                            currentIndex = 0
                            currentQueueIsFullSurah = false
                            _state.value = _state.value.copy(isPlaying = false, isBuffering = false)
                            abandonAudioFocus()
                            unregisterNoisyReceiver()
                            appContext?.let { context ->
                                runCatching { QuranPlaybackService.stopService(context) }
                            }
                        }
                    }
                }.onFailure { error ->
                    failPlayback(error, "Audio completion failed", generation, completedPlayer)
                }
            }

            mp.setOnErrorListener { failedPlayer, what, extra ->
                if (isCurrentPlayer(failedPlayer, generation)) {
                    failPlayback(
                        IllegalStateException("MediaPlayer error $what/$extra"),
                        "Audio playback unavailable",
                        generation,
                        failedPlayer
                    )
                } else {
                    releaseStalePlayer(failedPlayer)
                }
                true
            }

            mp.prepareAsync()
        } catch (error: Exception) {
            failPlayback(error, "Unable to prepare audio", generation, mp)
        }
    }

    fun togglePlayPause() {
        val mp = mediaPlayer ?: return
        val generation = playbackGeneration.get()
        val isPlaying = runCatching { mp.isPlaying }.getOrElse { error ->
            failPlayback(error, "Audio player state is unavailable", generation, mp)
            return
        }
        if (isPlaying) {
            pauseIfPlaying()
            return
        }

        val focusGranted = runCatching { requestAudioFocus() }.getOrElse { error ->
            failPlayback(error, "Unable to resume audio focus", generation, mp)
            return
        }
        if (focusGranted) {
            resumeIfPrepared()
        } else {
            _state.value = _state.value.copy(
                isPlaying = false,
                errorMessage = "Audio focus is busy with another app"
            )
        }
    }

    private fun failPlayback(
        error: Throwable,
        fallback: String,
        expectedGeneration: Long? = null,
        expectedPlayer: MediaPlayer? = null
    ) {
        if (expectedGeneration != null && playbackGeneration.get() != expectedGeneration) return
        if (expectedPlayer != null && mediaPlayer !== expectedPlayer) return

        playbackGeneration.incrementAndGet()
        cancelRecitationTimer()
        _state.value = _state.value.copy(
            isPlaying = false,
            isBuffering = false,
            errorMessage = error.localizedMessage?.takeIf { it.isNotBlank() } ?: fallback
        )
        releasePlayer(abandonFocus = true)
        currentQueue = emptyList()
        currentIndex = 0
        currentQueueIsFullSurah = false
        appContext?.let { context ->
            runCatching { QuranPlaybackService.stopService(context) }
        }
    }

    private fun pauseIfPlaying() {
        val mp = mediaPlayer ?: return
        val generation = playbackGeneration.get()
        val isPlaying = runCatching { mp.isPlaying }.getOrElse { error ->
            failPlayback(error, "Audio player state is unavailable", generation, mp)
            return
        }
        if (!isPlaying) return

        runCatching {
            mp.pause()
            _state.value = _state.value.copy(isPlaying = false)
            syncForegroundService(isPlaying = false)
        }.onFailure { error ->
            failPlayback(error, "Unable to pause audio", generation, mp)
        }
    }

    private fun resumeIfPrepared() {
        val mp = mediaPlayer ?: return
        val generation = playbackGeneration.get()
        if (!isCurrentPlayer(mp, generation)) return
        runCatching {
            mp.start()
            _state.value = _state.value.copy(isPlaying = true, isBuffering = false, errorMessage = null)
            syncForegroundService(isPlaying = true)
        }.onFailure { error ->
            failPlayback(error, "Unable to resume audio", generation, mp)
        }
    }

    fun stop() {
        playbackGeneration.incrementAndGet()
        pausedByTransientFocus = false
        cancelRecitationTimer()
        releasePlayer(abandonFocus = true)
        currentQueue = emptyList()
        currentIndex = 0
        currentQueueIsFullSurah = false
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
        QuranPlaybackService.syncNotification(ctx, title, subtitle, isPlaying)
    }

    @Suppress("DEPRECATION")
    private fun requestAudioFocus(): Boolean {
        val am = audioManager ?: return true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .build()
                )
                .setAcceptsDelayedFocusGain(true)
                .setOnAudioFocusChangeListener(focusChangeListener)
                .build()
            audioFocusRequest = request
            return am.requestAudioFocus(request) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        }

        return am.requestAudioFocus(
            focusChangeListener,
            AudioManager.STREAM_MUSIC,
            AudioManager.AUDIOFOCUS_GAIN
        ) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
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

    private fun isCurrentPlayer(player: MediaPlayer, generation: Long): Boolean {
        return playbackGeneration.get() == generation && mediaPlayer === player
    }

    private fun releaseStalePlayer(player: MediaPlayer) {
        runCatching { player.setOnPreparedListener(null) }
        runCatching { player.setOnCompletionListener(null) }
        runCatching { player.setOnErrorListener(null) }
        runCatching { player.release() }
    }

    private fun releasePlayer(abandonFocus: Boolean = true) {
        val oldPlayer = mediaPlayer
        mediaPlayer = null
        if (oldPlayer != null) {
            runCatching { oldPlayer.setOnPreparedListener(null) }
            runCatching { oldPlayer.setOnCompletionListener(null) }
            runCatching { oldPlayer.setOnErrorListener(null) }
            runCatching { oldPlayer.stop() }
            runCatching { oldPlayer.release() }
        }
        if (abandonFocus) {
            abandonAudioFocus()
            unregisterNoisyReceiver()
        }
    }

}

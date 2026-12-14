package com.example.audio

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random

enum class AmbientSoundscape(val titleArabic: String, val subtitleArabic: String) {
    DAWN_BREEZE("نسيم الفجر", "هواء هادئ ونسائم لطيفة"),
    TRANQUIL_WATER("خرير السكينة", "صوت ماءٍ رقيق مريح للقلب"),
    SACRED_HARMONIC("رنين السكون", "تناغم صوتي خافت للتأمل")
}

data class AmbientSoundState(
    val isMuted: Boolean = true,
    val isPlaying: Boolean = false,
    val soundscape: AmbientSoundscape = AmbientSoundscape.DAWN_BREEZE
)

/**
 * Pure Kotlin real-time synthesized ultra-soft ambient soundscape engine using AudioTrack.
 * Produces calming wind, water/rain, or warm low harmonic drones with zero external assets.
 */
class AmbientSoundEngine(private val scope: CoroutineScope) {

    private val _state = MutableStateFlow(AmbientSoundState())
    val state: StateFlow<AmbientSoundState> = _state.asStateFlow()

    private var streamJob: Job? = null
    private var chimeJob: Job? = null

    @Volatile
    private var activeStreamTrack: AudioTrack? = null

    @Volatile
    private var streamGeneration: Long = 0L

    @Volatile
    private var currentSoundscape: AmbientSoundscape = AmbientSoundscape.DAWN_BREEZE

    @Volatile
    private var targetGain: Float = 0f

    fun activateFromUserGesture(unmuteIfInitial: Boolean = false) {
        if (unmuteIfInitial && _state.value.isMuted) {
            _state.update { it.copy(isMuted = false) }
        }
        if (!_state.value.isMuted) {
            startStreamIfNeeded()
        }
    }

    fun toggleMute() {
        val nextMuted = !_state.value.isMuted
        _state.update { it.copy(isMuted = nextMuted) }
        if (nextMuted) {
            stopStreamSmoothly()
        } else {
            startStreamIfNeeded()
        }
    }

    fun mute() {
        if (!_state.value.isMuted) {
            _state.update { it.copy(isMuted = true) }
            stopStreamSmoothly()
        }
    }

    fun setSoundscape(soundscape: AmbientSoundscape) {
        currentSoundscape = soundscape
        _state.update { it.copy(soundscape = soundscape) }
        if (_state.value.isMuted) {
            _state.update { it.copy(isMuted = false) }
            startStreamIfNeeded()
        } else {
            startStreamIfNeeded()
        }
    }

    fun cycleSoundscape() {
        val all = AmbientSoundscape.entries
        val next = all[(all.indexOf(_state.value.soundscape) + 1) % all.size]
        setSoundscape(next)
    }

    /**
     * Plays a whisper-soft, brief harmonic chime on tactile Dhikr interactions when unmuted.
     */
    fun playSoftDhikrPulse() {
        if (_state.value.isMuted) return
        chimeJob?.cancel()
        chimeJob = scope.launch(Dispatchers.Default) {
            val sampleRate = 22050
            val durationSamples = (sampleRate * 0.16f).toInt()
            val buffer = ShortArray(durationSamples)
            val freq1 = 528.0
            val freq2 = 792.0
            for (i in 0 until durationSamples) {
                val t = i.toDouble() / sampleRate
                val attack = (i / (sampleRate * 0.015)).coerceIn(0.0, 1.0)
                val decay = kotlin.math.exp(-t * 18.0)
                val wave = 0.7 * sin(2.0 * PI * freq1 * t) + 0.3 * sin(2.0 * PI * freq2 * t)
                val sample = (wave * attack * decay * 0.08 * Short.MAX_VALUE).toInt()
                buffer[i] = sample.coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
            }
            var track: AudioTrack? = null
            try {
                track = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setSampleRate(sampleRate)
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setBufferSizeInBytes(buffer.size * 2)
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .build()
                track.write(buffer, 0, buffer.size)
                track.play()
                delay(190L)
            } catch (_: Throwable) {
            } finally {
                try {
                    track?.stop()
                    track?.release()
                } catch (_: Throwable) {
                }
            }
        }
    }

    private fun startStreamIfNeeded() {
        targetGain = 1f
        if (streamJob?.isActive == true) return
        _state.update { it.copy(isPlaying = true) }

        val generation = ++streamGeneration
        streamJob = scope.launch(Dispatchers.Default) {
            val sampleRate = 22050
            val minBuf = AudioTrack.getMinBufferSize(
                sampleRate,
                AudioFormat.CHANNEL_OUT_MONO,
                AudioFormat.ENCODING_PCM_16BIT
            ).coerceAtLeast(2048)

            var track: AudioTrack? = null
            try {
                val createdTrack = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setSampleRate(sampleRate)
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setBufferSizeInBytes(minBuf)
                    .setTransferMode(AudioTrack.MODE_STREAM)
                    .build()
                track = createdTrack
                if (!isActive || generation != streamGeneration) {
                    runCatching { createdTrack.release() }
                    track = null
                    return@launch
                }
                activeStreamTrack = createdTrack
                createdTrack.play()

                val chunkSamples = minBuf / 2
                val pcm = ShortArray(chunkSamples)
                val rng = Random(42)
                var lp1 = 0f
                var lp2 = 0f
                var lpDroplet = 0f
                var dropletAmp = 0f
                var dropletPhase = 0.0
                var dropletFreq = 840.0
                var phaseA = 0.0
                var phaseB = 0.0
                var phaseC = 0.0
                var lfoPhase = 0.0
                var gainEnvelope = 0f

                while (isActive && generation == streamGeneration &&
                    (targetGain > 0.001f || gainEnvelope > 0.005f)
                ) {
                    val mode = currentSoundscape
                    for (i in 0 until chunkSamples) {
                        gainEnvelope += (targetGain - gainEnvelope) * 0.0012f
                        lfoPhase += 2.0 * PI * 0.11 / sampleRate
                        if (lfoPhase > 2.0 * PI) lfoPhase -= 2.0 * PI
                        val breathLfo = (0.65 + 0.35 * sin(lfoPhase)).toFloat()

                        val rawSample = when (mode) {
                            AmbientSoundscape.DAWN_BREEZE -> {
                                val white = rng.nextFloat() * 2f - 1f
                                // Ultra-smooth 2-pole low-pass for gentle air breeze
                                lp1 += 0.032f * (white - lp1)
                                lp2 += 0.018f * (lp1 - lp2)
                                lp2 * breathLfo * 0.34f
                            }
                            AmbientSoundscape.TRANQUIL_WATER -> {
                                val white = rng.nextFloat() * 2f - 1f
                                lp1 += 0.095f * (white - lp1)
                                lpDroplet += 0.045f * (lp1 - lpDroplet)
                                // Occasional delicate water droplet shimmer
                                if (dropletAmp < 0.002f && rng.nextInt(14000) == 0) {
                                    dropletAmp = 0.08f
                                    dropletFreq = 620.0 + rng.nextDouble() * 440.0
                                }
                                dropletPhase += 2.0 * PI * dropletFreq / sampleRate
                                if (dropletPhase > 2.0 * PI) dropletPhase -= 2.0 * PI
                                val dropWave = sin(dropletPhase).toFloat() * dropletAmp
                                dropletAmp *= 0.9965f
                                ((lpDroplet * 0.24f) + dropWave) * breathLfo
                            }
                            AmbientSoundscape.SACRED_HARMONIC -> {
                                phaseA += 2.0 * PI * 110.0 / sampleRate
                                phaseB += 2.0 * PI * 164.81 / sampleRate
                                phaseC += 2.0 * PI * 220.0 / sampleRate
                                if (phaseA > 2.0 * PI) phaseA -= 2.0 * PI
                                if (phaseB > 2.0 * PI) phaseB -= 2.0 * PI
                                if (phaseC > 2.0 * PI) phaseC -= 2.0 * PI
                                val chord = (0.55 * sin(phaseA) + 0.30 * sin(phaseB) + 0.15 * sin(phaseC)).toFloat()
                                chord * breathLfo * 0.075f
                            }
                        }

                        val scaled = (rawSample * gainEnvelope * 0.28f * Short.MAX_VALUE).toInt()
                        pcm[i] = scaled.coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                    }
                    val writeResult = createdTrack.write(pcm, 0, pcm.size)
                    if (writeResult < 0) break
                }
            } catch (_: Throwable) {
            } finally {
                if (activeStreamTrack === track) {
                    activeStreamTrack = null
                }
                if (generation == streamGeneration) {
                    _state.update { it.copy(isPlaying = false) }
                }
                try {
                    track?.stop()
                    track?.release()
                } catch (_: Throwable) {
                }
            }
        }
    }

    private fun stopStreamSmoothly() {
        targetGain = 0f
        val stoppingGeneration = streamGeneration
        scope.launch {
            delay(320L)
            if (targetGain == 0f && stoppingGeneration == streamGeneration) {
                streamGeneration += 1L
                streamJob?.cancel()
                streamJob = null
                _state.update { it.copy(isPlaying = false) }
            }
        }
    }

    /**
     * Immediately releases every app-owned audio track when the Activity leaves the foreground.
     * This is intentionally different from the short fade used by the in-app mute button.
     */
    fun stopForBackground() {
        streamGeneration += 1L
        targetGain = 0f
        streamJob?.cancel()
        streamJob = null
        chimeJob?.cancel()
        chimeJob = null

        activeStreamTrack?.let { track ->
            runCatching { track.pause() }
            runCatching { track.flush() }
            runCatching { track.stop() }
            runCatching { track.release() }
        }
        activeStreamTrack = null

        _state.update { it.copy(isMuted = true, isPlaying = false) }
    }

    fun release() {
        stopForBackground()
    }
}

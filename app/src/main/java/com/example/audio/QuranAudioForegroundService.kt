package com.example.audio

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder
import android.content.pm.ServiceInfo
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import com.example.MainActivity
import com.example.R

internal interface QuranAudioTransport {
    fun togglePlayPause()
    fun pause()
    fun next()
    fun previous()
    fun stop()
}

private const val AUDIO_AUDIO_NOTIFICATION_ID = 7104
private const val AUDIO_AUDIO_CHANNEL_ID = "sakeenah_quran_playback"

object QuranAudioPlaybackBridge {
    const val ACTION_UPDATE = "com.example.sakeenah.audio.UPDATE"
    const val ACTION_TOGGLE = "com.example.sakeenah.audio.TOGGLE"
    const val ACTION_PAUSE = "com.example.sakeenah.audio.PAUSE"
    const val ACTION_NEXT = "com.example.sakeenah.audio.NEXT"
    const val ACTION_PREVIOUS = "com.example.sakeenah.audio.PREVIOUS"
    const val ACTION_STOP = "com.example.sakeenah.audio.STOP"

    @Volatile
    internal var transport: QuranAudioTransport? = null

    @Volatile
    var latestState: AudioPlaybackState = AudioPlaybackState()
        private set

    fun publish(context: Context, state: AudioPlaybackState) {
        latestState = state
        val serviceIntent = Intent(context, QuranAudioForegroundService::class.java)
            .setAction(ACTION_UPDATE)
        if (state.activeSurahNumber == 0) {
            context.stopService(serviceIntent)
            return
        }
        runCatching {
            ContextCompat.startForegroundService(context, serviceIntent)
        }
    }
}

class QuranAudioForegroundService : Service() {
    private var mediaSession: MediaSession? = null
    private var noisyReceiverRegistered = false

    private val becomingNoisyReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
                QuranAudioPlaybackBridge.transport?.pause()
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        ensureNotificationChannel()
        mediaSession = MediaSession(this, "SAKEENAH_QURAN_PLAYBACK").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() {
                    QuranAudioPlaybackBridge.transport?.togglePlayPause()
                }

                override fun onPause() {
                    QuranAudioPlaybackBridge.transport?.pause()
                }

                override fun onSkipToNext() {
                    QuranAudioPlaybackBridge.transport?.next()
                }

                override fun onSkipToPrevious() {
                    QuranAudioPlaybackBridge.transport?.previous()
                }

                override fun onStop() {
                    QuranAudioPlaybackBridge.transport?.stop()
                }
            })
            isActive = true
        }

        runCatching {
            ContextCompat.registerReceiver(
                this,
                becomingNoisyReceiver,
                IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY),
                ContextCompat.RECEIVER_NOT_EXPORTED
            )
            noisyReceiverRegistered = true
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            QuranAudioPlaybackBridge.ACTION_TOGGLE ->
                QuranAudioPlaybackBridge.transport?.togglePlayPause()
            QuranAudioPlaybackBridge.ACTION_PAUSE ->
                QuranAudioPlaybackBridge.transport?.pause()
            QuranAudioPlaybackBridge.ACTION_NEXT ->
                QuranAudioPlaybackBridge.transport?.next()
            QuranAudioPlaybackBridge.ACTION_PREVIOUS ->
                QuranAudioPlaybackBridge.transport?.previous()
            QuranAudioPlaybackBridge.ACTION_STOP ->
                QuranAudioPlaybackBridge.transport?.stop()
        }
        updateNotificationAndSession()
        return START_NOT_STICKY
    }

    private fun updateNotificationAndSession() {
        val state = QuranAudioPlaybackBridge.latestState
        if (state.activeSurahNumber == 0) {
            mediaSession?.isActive = false
            ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
            stopSelf()
            return
        }

        val isPlaying = state.isPlaying || state.isBuffering
        val title = "القرآن الكريم • سورة ${state.activeSurahNumber} • الآية ${state.activeAyahNumber}"
        val reciter = state.reciter.arabicName

        mediaSession?.let { session ->
            val actions = PlaybackState.ACTION_PLAY or
                PlaybackState.ACTION_PAUSE or
                PlaybackState.ACTION_PLAY_PAUSE or
                PlaybackState.ACTION_SKIP_TO_NEXT or
                PlaybackState.ACTION_SKIP_TO_PREVIOUS or
                PlaybackState.ACTION_STOP
            val playbackState = when {
                state.isBuffering -> PlaybackState.STATE_BUFFERING
                state.isPlaying -> PlaybackState.STATE_PLAYING
                else -> PlaybackState.STATE_PAUSED
            }
            session.setPlaybackState(
                PlaybackState.Builder()
                    .setActions(actions)
                    .setState(playbackState, PlaybackState.PLAYBACK_POSITION_UNKNOWN, 1f)
                    .build()
            )
            session.setMetadata(
                MediaMetadata.Builder()
                    .putString(MediaMetadata.METADATA_KEY_TITLE, title)
                    .putString(MediaMetadata.METADATA_KEY_ARTIST, reciter)
                    .putString(MediaMetadata.METADATA_KEY_ALBUM, "سَكِينَة • القرآن الكريم")
                    .build()
            )
            session.isActive = true
        }

        val base = NotificationCompat.Builder(this, AUDIO_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(reciter)
            .setContentIntent(openAppPendingIntent())
            .setCategory(NotificationCompat.CATEGORY_TRANSPORT)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOnlyAlertOnce(true)
            .setOngoing(isPlaying)
            .addAction(
                android.R.drawable.ic_media_previous,
                "السابق",
                servicePendingIntent(QuranAudioPlaybackBridge.ACTION_PREVIOUS, 7121)
            )
            .addAction(
                if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
                if (isPlaying) "إيقاف مؤقت" else "متابعة",
                servicePendingIntent(
                    if (isPlaying) QuranAudioPlaybackBridge.ACTION_PAUSE else QuranAudioPlaybackBridge.ACTION_TOGGLE,
                    7122
                )
            )
            .addAction(
                android.R.drawable.ic_media_next,
                "التالي",
                servicePendingIntent(QuranAudioPlaybackBridge.ACTION_NEXT, 7123)
            )
            .addAction(
                android.R.drawable.ic_menu_close_clear_cancel,
                "إيقاف",
                servicePendingIntent(QuranAudioPlaybackBridge.ACTION_STOP, 7124)
            )
            .build()

        val notification = mediaSession?.sessionToken?.let { token ->
            Notification.Builder.recoverBuilder(this, base)
                .setStyle(
                    Notification.MediaStyle()
                        .setMediaSession(token)
                        .setShowActionsInCompactView(0, 1, 2)
                )
                .build()
        } ?: base

        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                ServiceCompat.startForeground(
                    this,
                    AUDIO_NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(AUDIO_NOTIFICATION_ID, notification)
            }
        }
    }

    private fun openAppPendingIntent(): PendingIntent {
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        return PendingIntent.getActivity(
            this,
            7120,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun servicePendingIntent(action: String, requestCode: Int): PendingIntent {
        val intent = Intent(this, QuranAudioForegroundService::class.java).setAction(action)
        return PendingIntent.getService(
            this,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java) ?: return
            if (manager.getNotificationChannel(AUDIO_CHANNEL_ID) == null) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        AUDIO_CHANNEL_ID,
                        "تلاوة القرآن الكريم",
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        description = "التحكم بتشغيل تلاوة القرآن في الخلفية وشاشة القفل"
                        setShowBadge(false)
                    }
                )
            }
        }
    }

    override fun onDestroy() {
        if (noisyReceiverRegistered) {
            runCatching { unregisterReceiver(becomingNoisyReceiver) }
            noisyReceiverRegistered = false
        }
        runCatching {
            mediaSession?.isActive = false
            mediaSession?.release()
        }
        mediaSession = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null
}

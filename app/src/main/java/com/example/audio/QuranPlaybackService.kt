package com.example.audio

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.SystemClock
import android.app.AlarmManager
import androidx.core.app.NotificationCompat
import com.example.FlutterHostActivity
import com.example.R

class QuranPlaybackService : Service() {

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_TOGGLE -> {
                activeToggleHandler?.invoke()
                return START_NOT_STICKY
            }
            ACTION_STOP -> {
                activeStopHandler?.invoke()
                stopForegroundCompat()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_TIMER_EXPIRED -> {
                activeStopHandler?.invoke()
                stopForegroundCompat()
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_UPDATE -> {
                val title = intent.getStringExtra(EXTRA_TITLE) ?: getString(R.string.app_name)
                val subtitle = intent.getStringExtra(EXTRA_SUBTITLE) ?: ""
                val isPlaying = intent.getBooleanExtra(EXTRA_IS_PLAYING, false)
                showPlaybackNotification(title, subtitle, isPlaying)
            }
        }
        return START_NOT_STICKY
    }

    private fun showPlaybackNotification(title: String, subtitle: String, isPlaying: Boolean) {
        ensurePlaybackChannel(this)

        val openAppIntent = Intent(this, FlutterHostActivity::class.java).apply {
            this.flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPending = PendingIntent.getActivity(
            this,
            5100,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val togglePending = PendingIntent.getService(
            this,
            5101,
            Intent(this, QuranPlaybackService::class.java).apply { action = ACTION_TOGGLE },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopPending = PendingIntent.getService(
            this,
            5102,
            Intent(this, QuranPlaybackService::class.java).apply { action = ACTION_STOP },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val toggleLabel = if (isPlaying) "Pause" else "Play"
        val toggleIcon = if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play

        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(subtitle)
            .setContentIntent(contentPending)
            .setOngoing(isPlaying)
            .setOnlyAlertOnce(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .addAction(toggleIcon, toggleLabel, togglePending)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "Stop", stopPending)
            .build()

        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        }.onFailure { error ->
            activeServiceErrorHandler?.invoke(error)
            stopSelf()
        }
    }

    private fun stopForegroundCompat() {
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        }
    }

    override fun onDestroy() {
        stopForegroundCompat()
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL_ID = "sakeenah_audio_playback"
        private const val NOTIFICATION_ID = 4201
        private const val ACTION_UPDATE = "com.example.audio.ACTION_UPDATE"
        private const val ACTION_TOGGLE = "com.example.audio.ACTION_TOGGLE"
        private const val ACTION_STOP = "com.example.audio.ACTION_STOP"
        private const val ACTION_TIMER_EXPIRED = "com.example.audio.ACTION_TIMER_EXPIRED"
        private const val TIMER_PENDING_REQUEST_CODE = 5110
        private const val EXTRA_TITLE = "extra_title"
        private const val EXTRA_SUBTITLE = "extra_subtitle"
        private const val EXTRA_IS_PLAYING = "extra_is_playing"

        @Volatile
        var activeToggleHandler: (() -> Unit)? = null

        @Volatile
        var activeStopHandler: (() -> Unit)? = null

        @Volatile
        var activeServiceErrorHandler: ((Throwable) -> Unit)? = null

        fun syncNotification(
            context: Context,
            title: String,
            subtitle: String,
            isPlaying: Boolean
        ) {
            val intent = Intent(context, QuranPlaybackService::class.java).apply {
                action = ACTION_UPDATE
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_SUBTITLE, subtitle)
                putExtra(EXTRA_IS_PLAYING, isPlaying)
            }
            runCatching {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            }.onFailure { error ->
                activeServiceErrorHandler?.invoke(error)
            }
        }

        fun stopService(context: Context) {
            runCatching {
                context.stopService(Intent(context, QuranPlaybackService::class.java))
            }
        }

        /**
         * Schedule a wake-up stop against Android's monotonic clock. The deadline is
         * independent of track changes and continues while the Flutter screen is closed.
         */
        fun scheduleStopAfterDuration(context: Context, durationMinutes: Int): Long {
            require(durationMinutes in RecitationTimerPolicy.MIN_DURATION_MINUTES..RecitationTimerPolicy.MAX_DURATION_MINUTES) {
                "Duration is outside the supported range."
            }
            cancelStopTimer(context)
            val deadline = SystemClock.elapsedRealtime() + durationMinutes.toLong() * 60_000L
            val pendingIntent = timerPendingIntent(context)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.ELAPSED_REALTIME_WAKEUP,
                deadline,
                pendingIntent
            )
            return deadline
        }

        fun cancelStopTimer(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return
            alarmManager.cancel(timerPendingIntent(context))
        }

        private fun timerPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, QuranPlaybackService::class.java).apply {
                action = ACTION_TIMER_EXPIRED
            }
            return PendingIntent.getService(
                context,
                TIMER_PENDING_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        private fun ensurePlaybackChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Quran Background Recitation",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Ongoing controls for Quran audio recitation"
                    setShowBadge(false)
                }
                val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                manager?.createNotificationChannel(channel)
            }
        }
    }
}

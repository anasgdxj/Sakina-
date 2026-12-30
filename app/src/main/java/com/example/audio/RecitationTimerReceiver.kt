package com.example.audio

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class RecitationTimerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        if (intent?.action != ACTION_RECITATION_TIMER_EXPIRED) return
        val stopHandler = QuranPlaybackService.activeStopHandler
        if (stopHandler != null) {
            stopHandler.invoke()
        } else {
            // If playback state no longer exists, still remove the stale service notification.
            QuranPlaybackService.stopService(context.applicationContext)
        }
    }

    companion object {
        const val ACTION_RECITATION_TIMER_EXPIRED =
            "com.example.audio.ACTION_RECITATION_TIMER_EXPIRED"
    }
}

package com.example.audio

import android.content.Context

/**
 * One process-wide Quran player shared by the native Compose UI and Flutter add-to-app UI.
 * This keeps media-session controls and the foreground playback service attached to one player.
 */
object QuranAudioPlayerRegistry {
    @Volatile
    private var instance: QuranAudioPlayer? = null

    fun get(context: Context): QuranAudioPlayer {
        return instance ?: synchronized(this) {
            instance ?: QuranAudioPlayer(context.applicationContext).also { instance = it }
        }
    }
}

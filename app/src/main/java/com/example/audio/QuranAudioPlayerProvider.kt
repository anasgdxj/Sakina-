package com.example.audio

import android.content.Context

/**
 * Application-scoped Quran audio player shared by the native Kotlin UI and Flutter bridge.
 * A single instance keeps playback state and foreground-notification actions consistent
 * while the user moves between the two interfaces.
 */
object QuranAudioPlayerProvider {
    @Volatile
    private var instance: QuranAudioPlayer? = null

    fun get(context: Context): QuranAudioPlayer {
        return instance ?: synchronized(this) {
            instance ?: QuranAudioPlayer(context.applicationContext).also { instance = it }
        }
    }
}

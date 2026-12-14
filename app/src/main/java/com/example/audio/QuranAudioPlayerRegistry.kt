package com.example.audio

import android.content.Context

/**
 * One app-scoped player shared by the Kotlin Compose UI and Flutter's native bridge.
 * This prevents competing MediaPlayer instances and keeps notification controls attached
 * to the active player when users move between the two UI surfaces.
 */
object QuranAudioPlayerRegistry {
    @Volatile
    private var instance: QuranAudioPlayer? = null

    fun getInstance(context: Context): QuranAudioPlayer {
        return instance ?: synchronized(this) {
            instance ?: QuranAudioPlayer(context.applicationContext).also { instance = it }
        }
    }
}

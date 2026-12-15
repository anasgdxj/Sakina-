package com.example.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Handles only explicit PendingIntents created by our own home-screen widget.
 * This receiver is not exported, so other applications cannot modify the local counter.
 */
class TasbihWidgetActionReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val prefs = context.getSharedPreferences(PREFERENCES_FILE, Context.MODE_PRIVATE)
        when (intent.action) {
            TasbihAppWidgetProvider.ACTION_INCREMENT -> {
                val current = ((prefs.all[COUNT_KEY] as? Number)?.toLong() ?: 0L)
                    .coerceIn(0L, MAX_COUNT.toLong())
                val next = (current + 1L).coerceAtMost(MAX_COUNT.toLong()).toInt()
                prefs.edit().putInt(COUNT_KEY, next).apply()
                TasbihAppWidgetProvider.updateAll(context)
            }

            TasbihAppWidgetProvider.ACTION_RESET -> {
                prefs.edit().putInt(COUNT_KEY, 0).apply()
                TasbihAppWidgetProvider.updateAll(context)
            }
        }
    }

    private companion object {
        const val PREFERENCES_FILE = "FlutterSharedPreferences"
        const val COUNT_KEY = "flutter.tasbih_count"
        const val MAX_COUNT = 1_000_000_000
    }
}

package com.example.widgets

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Private receiver for the Next action created by the Sakeenah adhkar widget. */
class AdhkarWidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_NEXT) AdhkarHomeWidgetProvider.next(context)
    }

    companion object {
        const val ACTION_NEXT = "com.aistudio.nooralabad.qmrkzt.action.ADKAR_WIDGET_NEXT"
    }
}

package com.example.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import com.example.FlutterHostActivity
import com.example.R
import java.text.NumberFormat
import java.util.Locale

/**
 * Small launcher widget for quick tasbih counting.
 *
 * The counter deliberately uses the same SharedPreferences file/key as
 * shared_preferences on Flutter Android, so both surfaces share one local value.
 */
class TasbihAppWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        appWidgetIds.forEach { appWidgetId ->
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val ACTION_INCREMENT =
            "com.aistudio.nooralabad.qmrkzt.action.TASBIH_INCREMENT"
        const val ACTION_RESET =
            "com.aistudio.nooralabad.qmrkzt.action.TASBIH_RESET"

        private const val PREFERENCES_FILE = "FlutterSharedPreferences"
        private const val COUNT_KEY = "flutter.tasbih_count"
        private const val LOCALE_KEY = "flutter.app_locale"

        /** Refresh every installed copy of the widget after Flutter changes the count. */
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, TasbihAppWidgetProvider::class.java)
            manager.getAppWidgetIds(component).forEach { appWidgetId ->
                updateWidget(context, manager, appWidgetId)
            }
        }

        private fun updateWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFERENCES_FILE, Context.MODE_PRIVATE)
            val count = ((prefs.all[COUNT_KEY] as? Number)?.toLong() ?: 0L).coerceAtLeast(0L)
            val language = prefs.getString(LOCALE_KEY, "ar") ?: "ar"
            val isArabic = language == "ar"
            val numberLocale = when (language) {
                "ar" -> Locale("ar")
                "tr" -> Locale("tr")
                else -> Locale.ENGLISH
            }

            val views = RemoteViews(context.packageName, R.layout.sakeenah_tasbih_widget)
            views.setTextViewText(
                R.id.tasbih_widget_title,
                if (isArabic) "سَكِينَة • المسبحة" else "SAKEENAH • TASBIH"
            )
            views.setTextViewText(
                R.id.tasbih_widget_count,
                NumberFormat.getIntegerInstance(numberLocale).format(count)
            )
            views.setTextViewText(
                R.id.tasbih_widget_increment,
                if (isArabic) "+ تسبيح" else "+ Count"
            )
            views.setTextViewText(
                R.id.tasbih_widget_reset,
                if (isArabic) "تصفير" else "Reset"
            )
            views.setTextViewText(
                R.id.tasbih_widget_open,
                if (isArabic) "فتح سكينة" else "Open Sakeenah"
            )

            views.setOnClickPendingIntent(
                R.id.tasbih_widget_count,
                broadcastIntent(context, appWidgetId, ACTION_INCREMENT)
            )
            views.setOnClickPendingIntent(
                R.id.tasbih_widget_increment,
                broadcastIntent(context, appWidgetId + 1_000, ACTION_INCREMENT)
            )
            views.setOnClickPendingIntent(
                R.id.tasbih_widget_reset,
                broadcastIntent(context, appWidgetId + 2_000, ACTION_RESET)
            )

            val openIntent = Intent(context, FlutterHostActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPendingIntent = PendingIntent.getActivity(
                context,
                appWidgetId + 3_000,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.tasbih_widget_open, openPendingIntent)
            manager.updateAppWidget(appWidgetId, views)
        }

        private fun broadcastIntent(
            context: Context,
            requestCode: Int,
            action: String
        ): PendingIntent {
            val intent = Intent(context, TasbihWidgetActionReceiver::class.java).setAction(action)
            return PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}

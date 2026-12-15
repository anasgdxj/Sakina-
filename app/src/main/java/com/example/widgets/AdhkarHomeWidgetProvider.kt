package com.example.widgets

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import com.example.R
import com.example.audio.FloatingAdhkarCatalog

/** Offline adhkar widget backed by the same 44-entry catalogue as the Flutter app. */
class AdhkarHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { updateWidget(context, manager, it) }
    }

    companion object {
        private const val PREFS = "FlutterSharedPreferences"
        private const val INDEX_KEY = "sakeenah_widget_dhikr_index"
        private const val EXTRA_DESTINATION = "sakeenah_shortcut"

        private data class Dhikr(val ar: String, val enOrArabic: String, val source: String)

        // Only provide transliterations that were already present in the previous widget.
        // Other catalogue entries remain in their verified Arabic wording.
        private val existingEnglishLabels = mapOf(
            "subhanallah" to "Subhan Allah",
            "alhamdulillah" to "Alhamdulillah",
            "allahuakbar" to "Allahu Akbar",
            "istighfar" to "Astaghfirullah wa atubu ilayh"
        )

        private fun entries(context: Context): List<Dhikr> =
            FloatingAdhkarCatalog.load(context).map { item ->
                Dhikr(
                    ar = item.text,
                    enOrArabic = existingEnglishLabels[item.id] ?: item.text,
                    source = item.source.ifBlank { "من الأذكار المأثورة" }
                )
            }

        internal fun entryCount(context: Context): Int = entries(context).size

        fun next(context: Context) {
            val items = entries(context)
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val current = prefs.getInt(INDEX_KEY, 0).coerceIn(0, items.lastIndex)
            prefs.edit().putInt(INDEX_KEY, (current + 1) % items.size).apply()
            updateAll(context)
        }

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, AdhkarHomeWidgetProvider::class.java)
            manager.getAppWidgetIds(component).forEach { updateWidget(context, manager, it) }
        }

        private fun updateWidget(context: Context, manager: AppWidgetManager, id: Int) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val items = entries(context)
            val selected = items[prefs.getInt(INDEX_KEY, 0).coerceIn(0, items.lastIndex)]
            val language = prefs.getString("flutter.app_locale", "ar") ?: "ar"
            val isArabic = language == "ar"
            val views = RemoteViews(context.packageName, R.layout.widget_adhkar_home)
            views.setTextViewText(R.id.adhkar_widget_title, if (isArabic) "سَكِينَة • ذِكْر" else "SAKEENAH • ADHKAR")
            views.setTextViewText(R.id.adhkar_widget_text, if (isArabic) selected.ar else selected.enOrArabic)
            views.setTextViewText(R.id.adhkar_widget_source, selected.source)
            views.setTextViewText(R.id.adhkar_widget_next, if (isArabic) "ذكر آخر" else "Next")
            views.setTextViewText(R.id.adhkar_widget_open, if (isArabic) "فتح الأذكار" else "Open adhkar")
            val nextIntent = Intent(context, AdhkarWidgetActionReceiver::class.java)
                .setAction(AdhkarWidgetActionReceiver.ACTION_NEXT)
            val nextPending = PendingIntent.getBroadcast(
                context, id + 8200, nextIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.adhkar_widget_next, nextPending)
            val openIntent = Intent(context, com.example.FlutterHostActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                putExtra(EXTRA_DESTINATION, "adhkar")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            val openPending = PendingIntent.getActivity(
                context, id + 8300, openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.adhkar_widget_root, openPending)
            views.setOnClickPendingIntent(R.id.adhkar_widget_open, openPending)
            manager.updateAppWidget(id, views)
        }
    }
}

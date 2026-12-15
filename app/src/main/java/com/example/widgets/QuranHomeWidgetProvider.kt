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

/** Quran resume widget backed by Flutter's local reading-position preferences. */
class QuranHomeWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { updateWidget(context, manager, it) }
    }

    companion object {
        private const val PREFS = "FlutterSharedPreferences"
        private const val EXTRA_DESTINATION = "sakeenah_shortcut"

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, QuranHomeWidgetProvider::class.java)
            manager.getAppWidgetIds(component).forEach { updateWidget(context, manager, it) }
        }

        private fun updateWidget(context: Context, manager: AppWidgetManager, id: Int) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val surah = (prefs.all["flutter.last_surah"] as? Number)?.toInt()?.coerceIn(1, 114) ?: 1
            val ayah = (prefs.all["flutter.last_ayah"] as? Number)?.toInt()?.coerceAtLeast(1) ?: 1
            val language = prefs.getString("flutter.app_locale", "ar") ?: "ar"
            val numberLocale = if (language == "ar") Locale("ar") else Locale.ENGLISH
            val views = RemoteViews(context.packageName, R.layout.widget_quran_home)
            views.setTextViewText(R.id.quran_widget_title, if (language == "ar") "سَكِينَة • متابعة القرآن" else "SAKEENAH • RESUME QURAN")
            views.setTextViewText(
                R.id.quran_widget_position,
                if (language == "ar") {
                    "السورة " + NumberFormat.getIntegerInstance(numberLocale).format(surah) +
                        "  •  الآية " + NumberFormat.getIntegerInstance(numberLocale).format(ayah)
                } else "Surah " + surah + "  •  Ayah " + ayah
            )
            views.setTextViewText(R.id.quran_widget_action, if (language == "ar") "متابعة القراءة" else "Continue reading")
            val intent = Intent(context, FlutterHostActivity::class.java).apply {
                action = Intent.ACTION_VIEW
                putExtra(EXTRA_DESTINATION, "quran_resume")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            val pending = PendingIntent.getActivity(
                context, id + 8100, intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.quran_widget_root, pending)
            manager.updateAppWidget(id, views)
        }
    }
}

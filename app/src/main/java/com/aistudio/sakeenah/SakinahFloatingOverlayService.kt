package com.aistudio.sakeenah

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import kotlin.math.abs

/** Periodic temporary system overlay, suppressed whenever the Sakinah host is foreground. */
class SakinahFloatingOverlayService : Service() {
    private lateinit var wm: WindowManager
    private val handler = Handler(Looper.getMainLooper())
    private var overlay: View? = null
    private var nextTask: Runnable? = null
    private var hideTask: Runnable? = null
    private var styleId = 10
    private var durationSeconds = 12
    private var intervalMinutes = 15
    private var snoozeMinutes = 30
    private var snoozedUntil = 0L
    private var dhikrIndex = 0
    private var downX = 0f
    private var downY = 0f
    private var startX = 0
    private var startY = 0

    private val adhkar = listOf(
        "سُبْحَانَ اللَّهِ",
        "الْحَمْدُ لِلَّهِ",
        "اللَّهُ أَكْبَرُ",
        "لَا إِلَهَ إِلَّا اللَّهُ",
        "أَسْتَغْفِرُ اللَّهَ وَأَتُوبُ إِلَيْهِ",
        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
        "سُبْحَانَ اللَّهِ الْعَظِيمِ",
        "لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ",
        "اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ",
        "رَضِيتُ بِاللَّهِ رَبًّا وَبِالْإِسْلَامِ دِينًا",
        "حَسْبِيَ اللَّهُ وَنِعْمَ الْوَكِيلُ",
        "اللَّهُمَّ اغْفِرْ لِي وَارْحَمْنِي",
        "اللَّهُمَّ أَعِنِّي عَلَى ذِكْرِكَ وَشُكْرِكَ وَحُسْنِ عِبَادَتِكَ",
        "يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ",
        "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْعَفْوَ وَالْعَافِيَةَ"
    )

    override fun onCreate() {
        super.onCreate()
        instance = this
        wm = getSystemService(WINDOW_SERVICE) as WindowManager
        createChannel()
        startForeground(NOTIFICATION_ID, notification())
        readSettings()
        schedule(1_500L)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            getSharedPreferences(PREFERENCES, MODE_PRIVATE).edit().putBoolean("enabled", false).apply()
            stopSelf()
            return START_NOT_STICKY
        }
        readSettings()
        if (!enabled()) {
            stopSelf()
            return START_NOT_STICKY
        }
        schedule(1_000L)
        return START_STICKY
    }

    private fun readSettings() {
        val p = getSharedPreferences(PREFERENCES, MODE_PRIVATE)
        styleId = p.getInt("styleId", 10).coerceIn(1, 30)
        durationSeconds = p.getInt("durationSeconds", 12).coerceIn(5, 60)
        intervalMinutes = p.getInt("intervalMinutes", 15).coerceIn(1, 180)
        snoozeMinutes = p.getInt("snoozeMinutes", 30).coerceIn(1, 240)
    }

    private fun enabled() = getSharedPreferences(PREFERENCES, MODE_PRIVATE).getBoolean("enabled", false)

    private fun schedule(delay: Long) {
        nextTask?.let(handler::removeCallbacks)
        nextTask = Runnable {
            if (!enabled()) { stopSelf(); return@Runnable }
            if (hostVisible || Build.VERSION.SDK_INT >= 23 && !android.provider.Settings.canDrawOverlays(this)) {
                hideOverlay()
                schedule(2_000L)
                return@Runnable
            }
            val snoozeLeft = snoozedUntil - System.currentTimeMillis()
            if (snoozeLeft > 0) { schedule(snoozeLeft); return@Runnable }
            showOverlay()
            hideTask?.let(handler::removeCallbacks)
            hideTask = Runnable {
                hideOverlay()
                schedule(intervalMinutes * 60_000L)
            }
            handler.postDelayed(hideTask!!, durationSeconds * 1_000L)
        }
        handler.postDelayed(nextTask!!, delay.coerceAtLeast(250L))
    }

    private fun showOverlay() {
        if (overlay != null || hostVisible) return
        val variant = styleId - 1
        val backgrounds = intArrayOf(
            Color.rgb(24, 36, 40), Color.rgb(28, 38, 55), Color.rgb(39, 31, 48),
            Color.rgb(31, 44, 36), Color.rgb(48, 37, 29), Color.rgb(30, 47, 53)
        )
        val accents = intArrayOf(
            Color.rgb(196, 164, 111), Color.rgb(140, 193, 225), Color.rgb(200, 165, 226),
            Color.rgb(157, 199, 147), Color.rgb(226, 183, 124), Color.rgb(139, 194, 185)
        )
        val bg = backgrounds[variant % backgrounds.size]
        val accent = accents[(variant * 5 + variant / 3) % accents.size]
        val vertical = variant % 3 == 0 || variant % 7 == 4
        val root = LinearLayout(this).apply {
            orientation = if (vertical) LinearLayout.VERTICAL else LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(dp(10 + variant % 7), dp(8 + variant % 5), dp(10 + variant % 7), dp(8 + variant % 5))
            background = GradientDrawable().apply {
                cornerRadius = floatArrayOf(7f, 13f, 19f, 26f, 34f, 48f)[variant % 6] * resources.displayMetrics.density
                setColor(bg)
                setStroke(if (variant % 5 == 0) dp(2) else dp(1), accent)
            }
            elevation = dp(8 + variant % 12).toFloat()
        }
        val appIcon = ImageView(this).apply {
            setImageDrawable(packageManager.getApplicationIcon(packageName))
            scaleType = ImageView.ScaleType.FIT_CENTER
        }
        root.addView(appIcon, LinearLayout.LayoutParams(dp(20 + variant % 10), dp(20 + (variant * 3) % 10)).apply {
            if (vertical) bottomMargin = dp(5) else marginEnd = dp(7)
        })
        val text = TextView(this).apply {
            this.text = adhkar[dhikrIndex]
            textSize = 12.5f + (variant % 5)
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            textDirection = View.TEXT_DIRECTION_RTL
            maxLines = 2
            setPadding(dp(9), 0, 0, 0)
            typeface = android.graphics.Typeface.create("sans-serif-medium", android.graphics.Typeface.BOLD)
        }
        root.addView(text, LinearLayout.LayoutParams(-2, -2).apply {
            if (vertical) gravity = Gravity.CENTER
        })
        dhikrIndex = (dhikrIndex + 1) % adhkar.size
        val type = if (Build.VERSION.SDK_INT >= 26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY else {
            @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE
        }
        val gravity = when (variant % 6) {
            0 -> Gravity.TOP or Gravity.CENTER_HORIZONTAL
            1 -> Gravity.CENTER_VERTICAL or Gravity.END
            2 -> Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
            3 -> Gravity.CENTER_VERTICAL or Gravity.START
            4 -> Gravity.TOP or Gravity.END
            else -> Gravity.BOTTOM or Gravity.START
        }
        val params = WindowManager.LayoutParams(
            -2, -2, type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply { this.gravity = gravity; x = dp(12); y = dp(76) }
        root.setOnTouchListener { view, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.rawX; downY = event.rawY; startX = params.x; startY = params.y; true
                }
                MotionEvent.ACTION_MOVE -> {
                    params.x = startX + (event.rawX - downX).toInt()
                    params.y = startY + (event.rawY - downY).toInt()
                    runCatching { wm.updateViewLayout(view, params) }; true
                }
                MotionEvent.ACTION_UP -> {
                    if (abs(event.rawX - downX) < dp(8) && abs(event.rawY - downY) < dp(8)) {
                        snoozedUntil = System.currentTimeMillis() + snoozeMinutes * 60_000L
                        hideOverlay()
                        schedule(snoozeMinutes * 60_000L)
                    }
                    true
                }
                else -> true
            }
        }
        runCatching { wm.addView(root, params); overlay = root }
    }

    private fun hideOverlay() {
        hideTask?.let(handler::removeCallbacks)
        hideTask = null
        overlay?.let { runCatching { wm.removeViewImmediate(it) } }
        overlay = null
    }

    private fun notification(): Notification {
        val launch = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(this, 7301, it, PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0))
        }
        val stop = PendingIntent.getService(this, 7302,
            Intent(this, SakinahFloatingOverlayService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or (if (Build.VERSION.SDK_INT >= 23) PendingIntent.FLAG_IMMUTABLE else 0))
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle("سكينة")
            .setContentText("تذكيرات الأذكار المؤقتة تعمل خارج التطبيق فقط")
            .setOngoing(true).setContentIntent(launch)
            .addAction(android.R.drawable.ic_media_pause, "إيقاف", stop)
            .setCategory(NotificationCompat.CATEGORY_SERVICE).build()
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "الأذكار العائمة", NotificationManager.IMPORTANCE_LOW)
            )
        }
    }

    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    override fun onDestroy() {
        nextTask?.let(handler::removeCallbacks)
        hideOverlay()
        if (instance === this) instance = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun hostChanged(visible: Boolean) {
        if (visible) { hideOverlay(); schedule(1_500L) } else schedule(1_000L)
    }

    companion object {
        const val PREFERENCES = "sakinah_floating_dhikr_native"
        private const val CHANNEL_ID = "sakinah_floating_dhikr"
        private const val NOTIFICATION_ID = 7301
        private const val ACTION_STOP = "com.aistudio.sakeenah.STOP_FLOATING_DHIKR"
        @Volatile private var hostVisible = true
        @Volatile private var instance: SakinahFloatingOverlayService? = null

        fun setHostVisible(context: Context, visible: Boolean) {
            hostVisible = visible
            instance?.hostChanged(visible)
        }
    }
}

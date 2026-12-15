package com.example.audio

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import androidx.core.app.NotificationCompat
import com.example.R

/** User-started system overlay with a visible stop notification and no background scheduling. */
class FloatingAdhkarOverlayService : Service() {
    private var windowManager: WindowManager? = null
    private var overlayView: View? = null
    private var dhikrItems: List<FloatingDhikrItem> = FloatingAdhkarCatalog.fallback
    private var activeDhikrIndex = 0

    private val overlayPreferences
        get() = getSharedPreferences(PREFERENCES_NAME, MODE_PRIVATE)

    override fun onCreate() {
        super.onCreate()
        dhikrItems = FloatingAdhkarCatalog.load(applicationContext)
        activeDhikrIndex = overlayPreferences.getInt(KEY_DHIKR_INDEX, 0)
            .coerceIn(0, dhikrItems.lastIndex.coerceAtLeast(0))
        isRunning = true
        createNotificationChannel()
        startAsForegroundService()
        attachOverlay()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (overlayView == null) attachOverlay()
        return START_NOT_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        removeOverlay()
        isRunning = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) stopForeground(STOP_FOREGROUND_REMOVE)
        else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        super.onDestroy()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "الأذكار العائمة", NotificationManager.IMPORTANCE_LOW).apply {
                    description = "إشعار مستمر للتحكم بنافذة الأذكار العائمة وإيقافها."
                }
            )
        }
    }

    private fun startAsForegroundService() {
        val stopIntent = Intent(this, FloatingAdhkarOverlayService::class.java).setAction(ACTION_STOP)
        val stopPending = PendingIntent.getService(
            this, 8401, stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("سَكِينَة • الأذكار العائمة")
            .setContentText("انقر للذكر التالي، واسحب النافذة لتحريكها. أوقفها من هنا.")
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "إيقاف", stopPending)
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun attachOverlay() {
        val manager = getSystemService(WINDOW_SERVICE) as? WindowManager ?: return
        windowManager = manager
        val density = resources.displayMetrics.density
        val metrics = resources.displayMetrics
        val overlayWidth = minOf(
            (metrics.widthPixels - 32 * density).toInt(),
            (360 * density).toInt()
        ).coerceAtLeast((1 * density).toInt())
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding((12 * density).toInt(), (8 * density).toInt(), (8 * density).toInt(), (8 * density).toInt())
            background = GradientDrawable().apply {
                setColor(0xF2182434.toInt())
                cornerRadius = 22 * density
                setStroke((1 * density).toInt(), 0xFFD8AE86.toInt())
            }
        }
        val text = TextView(this).apply {
            setText(dhikrForIndex(activeDhikrIndex))
            setTextColor(0xFFF5F1E8.toInt())
            textSize = 14f
            gravity = Gravity.CENTER
            textDirection = View.TEXT_DIRECTION_FIRST_STRONG
            maxLines = 14
            setPadding((5 * density).toInt(), 0, (9 * density).toInt(), 0)
            contentDescription = "انقر للانتقال إلى الذكر التالي، واسحب لتحريك النافذة"
        }
        val close = TextView(this).apply {
            setText("×")
            setTextColor(0xFFFFD5C8.toInt())
            textSize = 22f
            gravity = Gravity.CENTER
            setPadding((8 * density).toInt(), 0, (7 * density).toInt(), 0)
            contentDescription = "إيقاف الأذكار العائمة"
            setOnClickListener { stopSelf() }
        }
        root.addView(text, LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f))
        root.addView(close, LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT))

        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
        val preferences = overlayPreferences
        val params = WindowManager.LayoutParams(
            overlayWidth,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = preferences.getInt(KEY_POSITION_X, (20 * density).toInt())
                .coerceIn(0, (metrics.widthPixels - overlayWidth).coerceAtLeast(0))
            y = preferences.getInt(KEY_POSITION_Y, (180 * density).toInt())
                .coerceIn(0, (metrics.heightPixels - 160 * density).toInt().coerceAtLeast(0))
        }
        text.setOnTouchListener(createDragAndTapListener(text, params, manager))
        try {
            manager.addView(root, params)
            overlayView = root
        } catch (_: Exception) {
            stopSelf()
        }
    }

    private fun createDragAndTapListener(
        text: TextView,
        params: WindowManager.LayoutParams,
        manager: WindowManager
    ): View.OnTouchListener {
        var downX = 0f
        var downY = 0f
        var originX = 0
        var originY = 0
        var moved = false
        return View.OnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    downX = event.rawX
                    downY = event.rawY
                    originX = params.x
                    originY = params.y
                    moved = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - downX
                    val dy = event.rawY - downY
                    if (kotlin.math.abs(dx) > 4 || kotlin.math.abs(dy) > 4) moved = true
                    if (moved) {
                        params.x = originX + dx.toInt()
                        params.y = originY + dy.toInt()
                        overlayView?.let { runCatching { manager.updateViewLayout(it, params) } }
                    }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    val preferences = overlayPreferences.edit()
                        .putInt(KEY_POSITION_X, params.x)
                        .putInt(KEY_POSITION_Y, params.y)
                    if (!moved) {
                        activeDhikrIndex = (activeDhikrIndex + 1) % dhikrItems.size
                        text.text = dhikrForIndex(activeDhikrIndex)
                        preferences.putInt(KEY_DHIKR_INDEX, activeDhikrIndex)
                    }
                    preferences.apply()
                    true
                }
                else -> true
            }
        }
    }

    private fun removeOverlay() {
        val view = overlayView ?: return
        runCatching { windowManager?.removeView(view) }
        overlayView = null
    }

    private fun dhikrForIndex(index: Int): String =
        dhikrItems[Math.floorMod(index, dhikrItems.size)].text

    companion object {
        const val ACTION_STOP = "com.aistudio.nooralabad.qmrkzt.action.STOP_FLOATING_ADHKAR"
        private const val CHANNEL_ID = "sakeenah_floating_adhkar"
        private const val NOTIFICATION_ID = 8410
        private const val PREFERENCES_NAME = "floating_adhkar_overlay"
        private const val KEY_DHIKR_INDEX = "active_dhikr_index"
        private const val KEY_POSITION_X = "position_x"
        private const val KEY_POSITION_Y = "position_y"

        @Volatile var isRunning: Boolean = false
            private set
    }
}

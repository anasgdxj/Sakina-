package com.example.audio

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.ServiceInfo
import android.content.res.Configuration
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.speech.tts.TextToSpeech
import android.view.Gravity
import android.view.WindowManager
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.slideInVertically
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.getValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.unit.dp
import androidx.core.app.NotificationCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.LifecycleRegistry
import androidx.lifecycle.ViewModelStore
import androidx.lifecycle.ViewModelStoreOwner
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.setViewTreeLifecycleOwner
import androidx.lifecycle.setViewTreeViewModelStoreOwner
import androidx.savedstate.SavedStateRegistry
import androidx.savedstate.SavedStateRegistryController
import androidx.savedstate.SavedStateRegistryOwner
import androidx.savedstate.setViewTreeSavedStateRegistryOwner
import com.example.FlutterHostActivity
import com.example.R
import com.example.data.local.AthkarOverlayStylesCatalog
import com.example.data.local.LocalPreferencesDataStore
import com.example.data.local.SakeenahDatabase
import com.example.domain.model.OverlayAnimationType
import com.example.domain.model.OverlayPosition
import com.example.ui.components.AthkarOverlayRenderer
import com.example.ui.theme.NightGoldPrimary
import com.example.ui.theme.NoorOverlayTheme
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.collect
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlin.math.roundToInt
import java.util.Locale

private data class OverlayServiceState(
    val visible: Boolean = false,
    val styleId: Int = FloatingAdhkarOverlayDefaults.STYLE_ID,
    val dhikr: FloatingDhikrItem = FloatingAdhkarCatalog.fallback.first(),
    val opacity: Float = FloatingAdhkarOverlayDefaults.OPACITY,
    val fontSizeSp: Float = FloatingAdhkarOverlayDefaults.FONT_SIZE_SP,
    val autoDismissSeconds: Int = FloatingAdhkarOverlayDefaults.VISIBLE_SECONDS,
    val repeatIntervalSeconds: Int = FloatingAdhkarOverlayDefaults.HIDDEN_SECONDS,
    val repeatIntervalMinutes: Int = 15,
    val hapticEnabled: Boolean = true,
    val animationPreset: String = "slide",
    val passThroughEnabled: Boolean = false,
    val autoSpeak: Boolean = false,
    val quietHoursEnabled: Boolean = false,
    val quietHoursStartMinute: Int = 23 * 60,
    val quietHoursEndMinute: Int = 6 * 60,
    val pauseGames: Boolean = false,
    val pauseVideo: Boolean = false,
    val pauseCamera: Boolean = false,
    val expanded: Boolean = false,
    val tasbihCount: Int = 0,
    val autoDismissProgress: Float = 1f
)

/**
 * Floating dhikr island ported from Noor Al-Abad's original Compose renderer.
 * It keeps the original dynamic-island style, colors, entry motion and dwell cycle.
 */
class FloatingAdhkarOverlayService : Service(),
    LifecycleOwner,
    ViewModelStoreOwner,
    SavedStateRegistryOwner {

    companion object {
        const val ACTION_STOP = "com.aistudio.nooralabad.qmrkzt.action.STOP_FLOATING_ADHKAR"
        const val ACTION_SHOW_DHIKR = "com.aistudio.nooralabad.qmrkzt.action.SHOW_FLOATING_ADHKAR"

        private const val CHANNEL_ID = "sakeenah_floating_adhkar"
        private const val NOTIFICATION_ID = 8410
        private const val PREFERENCES_NAME = "floating_adhkar_overlay"
        private const val KEY_DHIKR_INDEX = "active_dhikr_index"

        @Volatile
        var isRunning: Boolean = false
            private set
    }

    private val lifecycleRegistry = LifecycleRegistry(this)
    private val backingViewModelStore = ViewModelStore()
    private val savedStateController = SavedStateRegistryController.create(this)

    override val lifecycle: Lifecycle get() = lifecycleRegistry
    override val viewModelStore: ViewModelStore get() = backingViewModelStore
    override val savedStateRegistry: SavedStateRegistry get() = savedStateController.savedStateRegistry

    private val serviceScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var windowManager: WindowManager? = null
    private var overlayView: ComposeView? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var autoDismissJob: Job? = null
    private var repeatJob: Job? = null
    private var dhikrItems: List<FloatingDhikrItem> = FloatingAdhkarCatalog.fallback
    private var dhikrCursor = 0

    private val uiState = MutableStateFlow(OverlayServiceState())
    private val localPreferences by lazy { LocalPreferencesDataStore(applicationContext) }
    private var settingsObserverJob: Job? = null
    private var personalDhikrsObserverJob: Job? = null
    private var appPauseMonitorJob: Job? = null
    private var manualOverrideUntilMs: Long = 0L
    private var usageTrackingInitialized: Boolean = false
    private var lastUsageEventTimestampMs: Long = 0L
    private var lastKnownForegroundPackage: String? = null
    private var textToSpeech: TextToSpeech? = null
    private var textToSpeechReady: Boolean = false

    private val overlayPreferences
        get() = getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    override fun onCreate() {
        super.onCreate()
        savedStateController.performRestore(null)
        lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_CREATE)
        lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_START)
        lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_RESUME)

        dhikrItems = FloatingAdhkarCatalog.load(applicationContext)
        dhikrCursor = overlayPreferences.getInt(KEY_DHIKR_INDEX, 0)
            .coerceIn(0, dhikrItems.lastIndex.coerceAtLeast(0))
        personalDhikrsObserverJob = serviceScope.launch {
            runCatching {
                SakeenahDatabase.getInstance(applicationContext)
                    .sakeenahDao()
                    .observeLocalCustomDhikrs()
                    .collect { entries ->
                        val previousNextItemId = dhikrItems.getOrNull(dhikrCursor)?.id
                        val curated = FloatingAdhkarCatalog.load(applicationContext)
                        val personal = entries.mapNotNull { entry ->
                            val text = entry.arabicText.trim()
                            if (text.isEmpty() || !FloatingAdhkarCatalog.isCompactForOverlay(text)) {
                                null
                            } else {
                                FloatingDhikrItem(
                                    id = "personal-" + entry.id,
                                    text = text.replace(Regex("\\s+"), " ").trim(),
                                    source = entry.sourceNote.trim()
                                )
                            }
                        }
                        val updated = curated + personal
                        val preservedIndex = previousNextItemId?.let { id ->
                            updated.indexOfFirst { it.id == id }.takeIf { it >= 0 }
                        }
                        dhikrItems = updated.ifEmpty { FloatingAdhkarCatalog.fallback }
                        dhikrCursor = preservedIndex ?: dhikrCursor.coerceIn(0, dhikrItems.lastIndex)
                    }
            }
        }
        windowManager = getSystemService(Context.WINDOW_SERVICE) as? WindowManager
        textToSpeech = TextToSpeech(applicationContext) { status ->
            textToSpeechReady = status == TextToSpeech.SUCCESS &&
                (textToSpeech?.setLanguage(Locale("ar")) ?: TextToSpeech.LANG_NOT_SUPPORTED) >= TextToSpeech.LANG_AVAILABLE
        }
        isRunning = true
        settingsObserverJob = serviceScope.launch {
            localPreferences.overlaySettingsFlow.collect { settings ->
                val previousStyleId = uiState.value.styleId
                uiState.update {
                    it.copy(
                        styleId = settings.selectedStyleId,
                        opacity = settings.opacity,
                        fontSizeSp = settings.fontSizeSp,
                        autoDismissSeconds = settings.autoDismissSeconds,
                        repeatIntervalSeconds = settings.repeatIntervalSeconds,
                        repeatIntervalMinutes = settings.repeatIntervalMinutes,
                        hapticEnabled = settings.hapticEnabled,
                        animationPreset = settings.animationPreset,
                        passThroughEnabled = settings.passThroughEnabled,
                        autoSpeak = settings.autoSpeak,
                        quietHoursEnabled = settings.quietHoursEnabled,
                        quietHoursStartMinute = settings.quietHoursStartMinute,
                        quietHoursEndMinute = settings.quietHoursEndMinute,
                        pauseGames = settings.pauseGames,
                        pauseVideo = settings.pauseVideo,
                        pauseCamera = settings.pauseCamera
                    )
                }
                updateWindowTouchPolicy(settings.passThroughEnabled)
                if (previousStyleId != settings.selectedStyleId) {
                    updateWindowPosition(AthkarOverlayStylesCatalog.byId(settings.selectedStyleId))
                }
                if (!uiState.value.visible && repeatJob?.isActive == true) {
                    scheduleNextOverlay()
                }
            }
        }

        appPauseMonitorJob = serviceScope.launch {
            while (true) {
                val settings = localPreferences.overlaySettingsFlow.first()
                val pauseConfigured = settings.pauseGames || settings.pauseVideo || settings.pauseCamera
                if (pauseConfigured &&
                    uiState.value.visible &&
                    System.currentTimeMillis() >= manualOverrideUntilMs &&
                    withContext(Dispatchers.IO) { shouldPauseForForegroundApp(settings) }
                ) {
                    autoDismissJob?.cancel()
                    uiState.update { it.copy(visible = false, autoDismissProgress = 0f) }
                    scheduleNextOverlay()
                }
                delay(3_000L)
            }
        }

        createNotificationChannel()
        startAsForegroundService()
        attachOverlayWindow()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action != ACTION_STOP && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
            !Settings.canDrawOverlays(this)
        ) {
            hideAndStopService()
            return START_NOT_STICKY
        }

        when (intent?.action) {
            ACTION_STOP -> {
                hideAndStopService()
                return START_NOT_STICKY
            }
            ACTION_SHOW_DHIKR -> triggerOverlayDisplay(manual = true)
            null -> triggerOverlayDisplay(manual = false)
            else -> triggerOverlayDisplay(manual = false)
        }
        return START_STICKY
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        updateWindowPosition(AthkarOverlayStylesCatalog.byId(uiState.value.styleId))
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        CHANNEL_ID,
                        "الأذكار العائمة",
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        description = "إشعار مستمر للتحكم بالجزيرة العائمة وإيقافها."
                        setShowBadge(false)
                    }
                )
            }
        }
    }

    private fun startAsForegroundService() {
        val openAppIntent = Intent(this, FlutterHostActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPending = PendingIntent.getActivity(
            this,
            8402,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val showNextIntent = Intent(this, FloatingAdhkarOverlayService::class.java).setAction(ACTION_SHOW_DHIKR)
        val showNextPending = PendingIntent.getService(
            this,
            8403,
            showNextIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(this, FloatingAdhkarOverlayService::class.java).setAction(ACTION_STOP)
        val stopPending = PendingIntent.getService(
            this,
            8404,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("سَكِينَة • الجزيرة العائمة")
            .setContentText("تظهر الجزيرة للذكر تلقائياً. يمكنك عرض ذكر جديد أو إيقافها من هنا.")
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setColor(0xFFD9A05B.toInt())
            .setContentIntent(openPending)
            .addAction(android.R.drawable.ic_media_play, "ذكر جديد", showNextPending)
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "إيقاف", stopPending)
            .build()

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun triggerOverlayDisplay(manual: Boolean = false) {
        repeatJob?.cancel()
        if (overlayView == null) attachOverlayWindow()

        serviceScope.launch {
            val settings = localPreferences.overlaySettingsFlow.first()
            val quietDelay = quietHoursRemainingMs(
                settings.quietHoursEnabled,
                settings.quietHoursStartMinute,
                settings.quietHoursEndMinute
            )
            if (manual) {
                manualOverrideUntilMs = System.currentTimeMillis() +
                    settings.autoDismissSeconds.coerceIn(3, 15) * 1_000L
            }
            val pausedByForegroundApp = !manual &&
                withContext(Dispatchers.IO) { shouldPauseForForegroundApp(settings) }
            if (!manual && (quietDelay > 0L || pausedByForegroundApp)) {
                uiState.update {
                    it.copy(
                        visible = false,
                        styleId = settings.selectedStyleId,
                        opacity = settings.opacity,
                        fontSizeSp = settings.fontSizeSp,
                        autoDismissSeconds = settings.autoDismissSeconds,
                        repeatIntervalMinutes = settings.repeatIntervalMinutes,
                        quietHoursEnabled = settings.quietHoursEnabled,
                        quietHoursStartMinute = settings.quietHoursStartMinute,
                        quietHoursEndMinute = settings.quietHoursEndMinute,
                        pauseGames = settings.pauseGames,
                        pauseVideo = settings.pauseVideo,
                        pauseCamera = settings.pauseCamera
                    )
                }
                scheduleNextOverlay()
                return@launch
            }
            val item = dhikrItems[dhikrCursor % dhikrItems.size]
            dhikrCursor = (dhikrCursor + 1) % dhikrItems.size
            overlayPreferences.edit().putInt(KEY_DHIKR_INDEX, dhikrCursor).apply()

            uiState.update {
                it.copy(
                    visible = true,
                    styleId = settings.selectedStyleId,
                    dhikr = item,
                    opacity = settings.opacity,
                    fontSizeSp = settings.fontSizeSp,
                    autoDismissSeconds = settings.autoDismissSeconds,
                    repeatIntervalSeconds = settings.repeatIntervalSeconds,
                    repeatIntervalMinutes = settings.repeatIntervalMinutes,
                    hapticEnabled = settings.hapticEnabled,
                    animationPreset = settings.animationPreset,
                    passThroughEnabled = settings.passThroughEnabled,
                    autoSpeak = settings.autoSpeak,
                    quietHoursEnabled = settings.quietHoursEnabled,
                    quietHoursStartMinute = settings.quietHoursStartMinute,
                    quietHoursEndMinute = settings.quietHoursEndMinute,
                    expanded = false,
                    autoDismissProgress = 1f
                )
            }
            updateWindowPosition(AthkarOverlayStylesCatalog.byId(settings.selectedStyleId))
            if (settings.autoSpeak) speakDhikr(item.text)
            restartAutoDismissTimer()
        }
    }

    private fun restartAutoDismissTimer() {
        autoDismissJob?.cancel()
        autoDismissJob = serviceScope.launch {
            val totalSeconds = uiState.value.autoDismissSeconds.coerceIn(3, 15)
            val stepMs = 50L
            val totalSteps = (totalSeconds * 1000L / stepMs).toInt().coerceAtLeast(1)
            var currentStep = totalSteps

            while (currentStep > 0 && uiState.value.visible) {
                if (!uiState.value.expanded) {
                    currentStep--
                    uiState.update {
                        it.copy(autoDismissProgress = currentStep.toFloat() / totalSteps.toFloat())
                    }
                }
                delay(stepMs)
            }

            if (uiState.value.visible) {
                if (uiState.value.expanded) {
                    uiState.update { it.copy(expanded = false) }
                    delay(260L)
                }
                uiState.update { it.copy(visible = false, autoDismissProgress = 0f) }
                scheduleNextOverlay()
            }
        }
    }

    private fun scheduleNextOverlay() {
        repeatJob?.cancel()
        repeatJob = serviceScope.launch {
            val settings = localPreferences.overlaySettingsFlow.first()
            val quietDelay = quietHoursRemainingMs(
                settings.quietHoursEnabled,
                settings.quietHoursStartMinute,
                settings.quietHoursEndMinute
            )
            val pausedByForegroundApp = withContext(Dispatchers.IO) {
                shouldPauseForForegroundApp(settings)
            }
            val delayMs = when {
                quietDelay > 0L -> quietDelay
                pausedByForegroundApp -> 5_000L
                else -> settings.repeatIntervalMinutes.coerceIn(5, 60) * 60_000L
            }
            delay(delayMs)
            if (isRunning && !uiState.value.visible &&
                (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(this@FloatingAdhkarOverlayService))
            ) {
                triggerOverlayDisplay()
            }
        }
    }

    private fun usageAccessGranted(): Boolean {
        return runCatching {
            val appOps = getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                packageName
            ) == AppOpsManager.MODE_ALLOWED
        }.getOrDefault(false)
    }

    private fun currentForegroundPackage(): String? {
        if (!usageAccessGranted()) {
            usageTrackingInitialized = false
            lastUsageEventTimestampMs = 0L
            lastKnownForegroundPackage = null
            return null
        }
        return runCatching {
            val usageStatsManager = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val now = System.currentTimeMillis()
            val beginTime = if (usageTrackingInitialized) {
                (lastUsageEventTimestampMs - 1L).coerceAtLeast(now - 7L * 24L * 60L * 60L * 1000L)
            } else {
                now - 7L * 24L * 60L * 60L * 1000L
            }
            val events = usageStatsManager.queryEvents(beginTime, now)
            val event = UsageEvents.Event()
            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val eventPackage = event.packageName ?: continue
                lastUsageEventTimestampMs = maxOf(lastUsageEventTimestampMs, event.timeStamp)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    when (event.eventType) {
                        UsageEvents.Event.ACTIVITY_RESUMED -> lastKnownForegroundPackage = eventPackage
                        UsageEvents.Event.ACTIVITY_PAUSED -> {
                            if (lastKnownForegroundPackage == eventPackage) lastKnownForegroundPackage = null
                        }
                    }
                } else {
                    when (event.eventType) {
                        UsageEvents.Event.MOVE_TO_FOREGROUND -> lastKnownForegroundPackage = eventPackage
                        UsageEvents.Event.MOVE_TO_BACKGROUND -> {
                            if (lastKnownForegroundPackage == eventPackage) lastKnownForegroundPackage = null
                        }
                    }
                }
            }
            usageTrackingInitialized = true
            lastKnownForegroundPackage?.takeIf { it != packageName }
        }.getOrElse {
            usageTrackingInitialized = false
            lastUsageEventTimestampMs = 0L
            lastKnownForegroundPackage = null
            null
        }
    }

    private fun shouldPauseForForegroundApp(settings: com.example.domain.model.OverlayCustomizationSettings): Boolean {
        if (!settings.pauseGames && !settings.pauseVideo && !settings.pauseCamera) return false
        val foregroundPackage = currentForegroundPackage() ?: return false
        val normalized = foregroundPackage.lowercase(Locale.ROOT)
        if (settings.pauseCamera && (
                normalized.contains("camera") ||
                    normalized == "com.google.android.googlecamera" ||
                    normalized == "com.sec.android.app.camera"
            )
        ) return true
        if (settings.pauseVideo && (
                normalized in setOf(
                    "com.google.android.youtube",
                    "com.google.android.apps.youtube.music",
                    "com.google.android.videos",
                    "com.netflix.mediaclient",
                    "com.amazon.avod.thirdpartyclient",
                    "com.disney.disneyplus",
                    "org.videolan.vlc",
                    "com.mxtech.videoplayer.ad",
                    "com.ss.android.ugc.aweme"
                ) || normalized.contains("youtube") ||
                    normalized.contains("netflix") ||
                    normalized.contains("video") ||
                    normalized.contains("disneyplus")
            )
        ) return true
        if (settings.pauseGames) {
            val knownGame = normalized in setOf(
                "com.tencent.ig",
                "com.vng.pubgmobile",
                "com.pubg.krmobile",
                "com.dts.freefireth",
                "com.dts.freefiremax",
                "com.roblox.client",
                "com.mojang.minecraftpe",
                "com.supercell.clashofclans",
                "com.supercell.clashroyale",
                "com.supercell.brawlstars",
                "com.mihoyo.genshinimpact",
                "com.activision.callofduty.shooter"
            ) || listOf("pubg", "freefire", "roblox", "minecraft", "clash", "brawl", "genshin", ".game", ".games").any(normalized::contains)
            if (knownGame) return true
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val isGameCategory = runCatching {
                    packageManager.getApplicationInfo(foregroundPackage, 0).category == ApplicationInfo.CATEGORY_GAME
                }.getOrDefault(false)
                if (isGameCategory) return true
            }
        }
        return false
    }

    private fun attachOverlayWindow() {
        if (overlayView != null) return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) return
        val manager = windowManager ?: return
        val params = createBaseLayoutParams()
        layoutParams = params

        val composeView = ComposeView(this).apply {
            setViewTreeLifecycleOwner(this@FloatingAdhkarOverlayService)
            setViewTreeViewModelStoreOwner(this@FloatingAdhkarOverlayService)
            setViewTreeSavedStateRegistryOwner(this@FloatingAdhkarOverlayService)
            setContent {
                val state by uiState.collectAsStateWithLifecycle()
                NoorOverlayTheme {
                    val style = AthkarOverlayStylesCatalog.byId(state.styleId)
                    val isMagnetic = style.animationType == OverlayAnimationType.MAGNETIC_EDGE_PILL ||
                        style.animationType == OverlayAnimationType.MAGNETIC_CHAT_HEAD

                    val enterTransition = when (state.animationPreset) {
                        "fade" -> fadeIn()
                        "slide" -> fadeIn() + slideInVertically(initialOffsetY = { -it / 2 })
                        "bounce" -> fadeIn() + scaleIn(initialScale = 0.58f)
                        "glow" -> fadeIn() + scaleIn(initialScale = 0.88f)
                        else -> fadeIn() + scaleIn(initialScale = 0.9f)
                    }
                    AnimatedVisibility(
                        visible = state.visible,
                        enter = enterTransition,
                        exit = fadeOut() + scaleOut(targetScale = 0.9f)
                    ) {
                        val dragModifier = if (isMagnetic && !state.expanded) {
                            Modifier.pointerInput(state.styleId) {
                                detectDragGestures(
                                    onDragEnd = { snapMagneticWindowToNearestEdge() },
                                    onDrag = { change, dragAmount ->
                                        change.consume()
                                        dragWindowBy(dragAmount.x, dragAmount.y)
                                    }
                                )
                            }
                        } else {
                            Modifier
                        }

                        Box(
                            modifier = Modifier
                                .padding(horizontal = 8.dp, vertical = 6.dp)
                                .then(dragModifier)
                        ) {
                            AthkarOverlayRenderer(
                                style = style,
                                dhikrText = state.dhikr.text,
                                dhikrSource = state.dhikr.source,
                                opacity = state.opacity,
                                fontSizeSp = state.fontSizeSp,
                                expanded = state.expanded,
                                tasbihCount = state.tasbihCount,
                                autoDismissProgress = state.autoDismissProgress,
                                hapticEnabled = state.hapticEnabled,
                                isPreviewMode = false,
                                onToggleExpand = {
                                    uiState.update { it.copy(expanded = !it.expanded) }
                                },
                                onIncrementTasbih = {
                                    uiState.update { it.copy(tasbihCount = it.tasbihCount + 1) }
                                    serviceScope.launch { runCatching { localPreferences.incrementFloatingAdhkarCount() } }
                                    restartAutoDismissTimer()
                                },
                                onDismiss = {
                                    autoDismissJob?.cancel()
                                    uiState.update {
                                        it.copy(visible = false, expanded = false, autoDismissProgress = 0f)
                                    }
                                    scheduleNextOverlay()
                                }
                            )
                        }
                    }
                }
            }
        }

        overlayView = composeView
        try {
            manager.addView(composeView, params)
            updateWindowPosition(AthkarOverlayStylesCatalog.byId(uiState.value.styleId))
        } catch (_: SecurityException) {
            hideAndStopService()
        } catch (_: WindowManager.BadTokenException) {
            hideAndStopService()
        }
    }

    private fun createBaseLayoutParams(): WindowManager.LayoutParams {
        val windowType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        return WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            windowType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
                if (uiState.value.passThroughEnabled) WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE else 0,
            PixelFormat.TRANSLUCENT
        ).apply {
            alpha = if (uiState.value.passThroughEnabled) uiState.value.opacity.coerceAtMost(0.8f) else 1f
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
            gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
            x = 0
            y = dpToPx(14)
        }
    }

    private fun updateWindowTouchPolicy(enabled: Boolean) {
        val params = layoutParams ?: return
        val manager = windowManager ?: return
        val view = overlayView ?: return
        params.flags = if (enabled) {
            params.flags or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
        } else {
            params.flags and WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE.inv()
        }
        params.alpha = if (enabled) uiState.value.opacity.coerceAtMost(0.8f) else 1f
        if (view.isAttachedToWindow) {
            runCatching { manager.updateViewLayout(view, params) }
        }
    }

    private fun quietHoursRemainingMs(enabled: Boolean, startMinute: Int, endMinute: Int): Long {
        if (!enabled) return 0L
        val start = startMinute.coerceIn(0, 1439)
        val end = endMinute.coerceIn(0, 1439)
        if (start == end) return 0L
        val calendar = java.util.Calendar.getInstance()
        val now = calendar.get(java.util.Calendar.HOUR_OF_DAY) * 60 +
            calendar.get(java.util.Calendar.MINUTE)
        val inQuietHours = if (start < end) {
            now >= start && now < end
        } else {
            now >= start || now < end
        }
        if (!inQuietHours) return 0L
        val minutesUntilEnd = ((end - now + 1440) % 1440).coerceAtLeast(1)
        return minutesUntilEnd * 60_000L
    }

    private fun speakDhikr(text: String) {
        if (!textToSpeechReady || text.isBlank()) return
        runCatching {
            textToSpeech?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "sakeenah-floating-dhikr")
        }
    }

    private fun updateWindowPosition(style: com.example.domain.model.AthkarOverlayStyle) {
        val params = layoutParams ?: return
        val manager = windowManager ?: return
        val view = overlayView ?: return

        val effectivePosition = if (style.animationType == OverlayAnimationType.ADAPTIVE_SMART_MODE) {
            val isLandscape = resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
            if (isLandscape) OverlayPosition.SIDE_EDGE else OverlayPosition.TOP_CENTER
        } else {
            style.position
        }

        when (effectivePosition) {
            OverlayPosition.TOP_CENTER -> {
                params.gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
                params.x = 0
                params.y = dpToPx(FloatingAdhkarOverlayDefaults.TOP_OFFSET_DP)
            }
            OverlayPosition.SIDE_EDGE -> {
                params.gravity = Gravity.END or Gravity.CENTER_VERTICAL
                params.x = dpToPx(4)
                params.y = 0
            }
            OverlayPosition.BOTTOM_SMART -> {
                params.gravity = Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL
                params.x = 0
                params.y = dpToPx(84)
            }
        }

        if (view.isAttachedToWindow) {
            runCatching { manager.updateViewLayout(view, params) }
        }
    }

    private fun dragWindowBy(dx: Float, dy: Float) {
        val params = layoutParams ?: return
        val manager = windowManager ?: return
        val view = overlayView ?: return
        val isEndAnchored = (params.gravity and Gravity.HORIZONTAL_GRAVITY_MASK) == Gravity.END
        params.x += if (isEndAnchored) -dx.roundToInt() else dx.roundToInt()
        params.y += dy.roundToInt()
        if (view.isAttachedToWindow) runCatching { manager.updateViewLayout(view, params) }
    }

    private fun snapMagneticWindowToNearestEdge() {
        val params = layoutParams ?: return
        val manager = windowManager ?: return
        val view = overlayView ?: return
        params.x = dpToPx(6)
        if (view.isAttachedToWindow) runCatching { manager.updateViewLayout(view, params) }
    }

    private fun dpToPx(dp: Int): Int =
        (dp * resources.displayMetrics.density).roundToInt()

    private fun hideAndStopService() {
        autoDismissJob?.cancel()
        repeatJob?.cancel()
        uiState.update { it.copy(visible = false) }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    private fun removeOverlay() {
        val view = overlayView ?: return
        runCatching { windowManager?.removeView(view) }
        overlayView = null
    }

    override fun onDestroy() {
        super.onDestroy()
        isRunning = false
        autoDismissJob?.cancel()
        repeatJob?.cancel()
        settingsObserverJob?.cancel()
        personalDhikrsObserverJob?.cancel()
        appPauseMonitorJob?.cancel()
        textToSpeechReady = false
        textToSpeech?.stop()
        textToSpeech?.shutdown()
        textToSpeech = null
        uiState.update { it.copy(visible = false) }
        removeOverlay()
        serviceScope.cancel()
        backingViewModelStore.clear()
        lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_PAUSE)
        lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_STOP)
        lifecycleRegistry.handleLifecycleEvent(Lifecycle.Event.ON_DESTROY)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }
}

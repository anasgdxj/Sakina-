package com.aistudio.sakeenah

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.net.Uri
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.example.audio.QuranAudioPlayer
import com.example.audio.QuranAudioPlayerRegistry
import com.example.data.local.LocalPreferencesDataStore
import com.example.data.local.SakeenahDatabase
import com.example.data.local.SakeenahSeedSurahs
import com.example.data.repository.QuranRepository
import com.example.audio.ReciterOption
import com.example.core.astro.CalculationMethod
import com.example.core.astro.PrayerCalculator
import com.example.core.i18n.AppLanguage
import com.example.notifications.PrayerReminderScheduler
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.google.android.gms.tasks.CancellationTokenSource
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import java.io.File
import java.util.Calendar

/**
 * ملحق Kotlin المخصص فقط لوظائف أندرويد الأصلية:
 * 1. قنوات إشعارات ومنبهات الصلوات الخمس (AlarmManager + BootRescheduleReceiver).
 * 2. خدمة التشغيل الصوتي بالخلفية وإدارة AudioFocusRequest.
 * 3. بث مستشعر القبلة الفوري (TYPE_ROTATION_VECTOR) عبر EventChannel.
 * 4. صلاحيات أندرويد ومشاركة الملفات المحلية بأمان عبر FileProvider.
 */
class SakeenahNativePlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler {

    private lateinit var appContext: Context
    private lateinit var methodChannel: MethodChannel
    private lateinit var qiblaChannel: EventChannel
    private lateinit var audioStateChannel: EventChannel
    private lateinit var audioPlayer: QuranAudioPlayer

    private var activity: Activity? = null
    private var pendingPermResult: MethodChannel.Result? = null
    private val pluginScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var audioStreamJob: Job? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        audioPlayer = QuranAudioPlayerRegistry.get(appContext)

        methodChannel = MethodChannel(binding.binaryMessenger, "com.aistudio.sakeenah/native")
        methodChannel.setMethodCallHandler(this)

        qiblaChannel = EventChannel(binding.binaryMessenger, "com.aistudio.sakeenah/qibla_azimuth")
        qiblaChannel.setStreamHandler(object : EventChannel.StreamHandler {
            private var sensorManager: SensorManager? = null
            private var listener: SensorEventListener? = null

            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                val sm = appContext.getSystemService(Context.SENSOR_SERVICE) as SensorManager
                val sensor = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: return
                val matrix = FloatArray(9)
                val orientation = FloatArray(3)
                val l = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent) {
                        SensorManager.getRotationMatrixFromVector(matrix, event.values)
                        SensorManager.getOrientation(matrix, orientation)
                        val deg = (Math.toDegrees(orientation[0].toDouble()) + 360.0) % 360.0
                        events.success(deg)
                    }

                    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
                }
                sm.registerListener(l, sensor, SensorManager.SENSOR_DELAY_UI)
                sensorManager = sm
                listener = l
            }

            override fun onCancel(arguments: Any?) {
                listener?.let { sensorManager?.unregisterListener(it) }
                listener = null
            }
        })

        audioStateChannel = EventChannel(binding.binaryMessenger, "com.aistudio.sakeenah/audio_state")
        audioStateChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                audioStreamJob?.cancel()
                audioStreamJob = pluginScope.launch {
                    audioPlayer.state.collectLatest { s ->
                        events.success(
                            mapOf(
                                "activeSurahNumber" to s.activeSurahNumber,
                                "activeAyahNumber" to s.activeAyahNumber,
                                "surahNumber" to s.activeSurahNumber,
                                "ayahNumber" to s.activeAyahNumber,
                                "isPlaying" to s.isPlaying,
                                "isBuffering" to s.isBuffering,
                                "errorMessage" to s.errorMessage
                            )
                        )
                    }
                }
            }

            override fun onCancel(arguments: Any?) {
                audioStreamJob?.cancel()
                audioStreamJob = null
            }
        })
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestAdhkarBatteryProtection" -> {
                try {
                    val powerManager = appContext.getSystemService(Context.POWER_SERVICE) as PowerManager
                    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        powerManager.isIgnoringBatteryOptimizations(appContext.packageName)
                    ) {
                        result.success(true)
                    } else {
                        val intent = Intent(
                            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:${appContext.packageName}")
                        )
                        val currentActivity = activity
                        if (currentActivity != null && intent.resolveActivity(appContext.packageManager) != null) {
                            currentActivity.startActivity(intent)
                            result.success(false)
                        } else {
                            val settingsIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            appContext.startActivity(settingsIntent)
                            result.success(false)
                        }
                    }
                } catch (error: Exception) {
                    result.error("BATTERY_PROTECTION_SETTINGS_FAILED", error.message, null)
                }
            }
            "isAdhkarBatteryProtected" -> {
                val powerManager = appContext.getSystemService(Context.POWER_SERVICE) as PowerManager
                result.success(
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        powerManager.isIgnoringBatteryOptimizations(appContext.packageName)
                )
            }
            "isFloatingIslandPermissionGranted" -> {
                result.success(
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        Settings.canDrawOverlays(appContext)
                )
            }
            "requestFloatingIslandPermission" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(appContext)) {
                    result.success(true)
                } else {
                    try {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:${appContext.packageName}")
                        )
                        val currentActivity = activity
                        if (currentActivity != null) {
                            currentActivity.startActivity(intent)
                        } else {
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            appContext.startActivity(intent)
                        }
                        result.success(false)
                    } catch (error: Exception) {
                        result.error("FLOATING_PERMISSION_SETTINGS_FAILED", error.message, null)
                    }
                }
            }
            "getFloatingDhikrSettings" -> {
                val prefs = appContext.getSharedPreferences(SakinahFloatingOverlayService.PREFERENCES, Context.MODE_PRIVATE)
                result.success(mapOf(
                    "enabled" to prefs.getBoolean("enabled", false),
                    "styleId" to prefs.getInt("styleId", 10),
                    "durationSeconds" to prefs.getInt("durationSeconds", 12),
                    "intervalMinutes" to prefs.getInt("intervalMinutes", 15),
                    "snoozeMinutes" to prefs.getInt("snoozeMinutes", 30)
                ))
            }
            "configureFloatingDhikr" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val styleId = (call.argument<Int>("styleId") ?: 10).coerceIn(1, 30)
                val duration = (call.argument<Int>("durationSeconds") ?: 12).coerceIn(5, 60)
                val interval = (call.argument<Int>("intervalMinutes") ?: 15).coerceIn(1, 180)
                val snooze = (call.argument<Int>("snoozeMinutes") ?: 30).coerceIn(1, 240)
                val saved = appContext.getSharedPreferences(SakinahFloatingOverlayService.PREFERENCES, Context.MODE_PRIVATE)
                    .edit().putBoolean("enabled", enabled).putInt("styleId", styleId)
                    .putInt("durationSeconds", duration).putInt("intervalMinutes", interval)
                    .putInt("snoozeMinutes", snooze).commit()
                if (!enabled) appContext.stopService(Intent(appContext, SakinahFloatingOverlayService::class.java))
                result.success(saved)
            }
            "startFloatingIsland" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(appContext)) {
                    result.error("FLOATING_PERMISSION_REQUIRED", "Display over other apps permission is required.", null)
                } else {
                    try {
                        val intent = Intent(appContext, SakinahFloatingOverlayService::class.java)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            appContext.startForegroundService(intent)
                        } else {
                            appContext.startService(intent)
                        }
                        result.success(true)
                    } catch (error: Exception) {
                        result.error("FLOATING_ISLAND_START_FAILED", error.message, null)
                    }
                }
            }
            "stopFloatingIsland" -> {
                result.success(appContext.stopService(Intent(appContext, SakinahFloatingOverlayService::class.java)))
            }
            "loadSurahDetails" -> {
                val surahNumber = call.argument<Int>("surahNumber")
                if (surahNumber == null || surahNumber !in 1..114) {
                    result.error("INVALID_SURAH", "A valid surah number from 1 to 114 is required.", null)
                } else {
                    pluginScope.launch {
                        try {
                            val metadata = SakeenahSeedSurahs.all114Surahs.firstOrNull { it.number == surahNumber }
                                ?: throw IllegalArgumentException("Surah metadata is unavailable.")
                            val database = SakeenahDatabase.getInstance(appContext)
                            database.ensureSeeded()
                            QuranRepository(database).ensureSurahCached(surahNumber, metadata.ayahCount)
                            val cached = database.sakeenahDao().observeAyahsForSurah(surahNumber).first()
                            result.success(mapOf(
                                "surahNumber" to surahNumber,
                                "expectedAyahCount" to metadata.ayahCount,
                                "cachedAyahCount" to cached.size,
                                "isComplete" to (cached.size == metadata.ayahCount),
                                "ayahs" to cached.map { ayah -> mapOf(
                                    "ayahNumber" to ayah.ayahNumber,
                                    "tafsirAr" to ayah.tafsirAr,
                                    "translationEn" to ayah.translationEn,
                                    "translationTr" to ayah.translationTr,
                                    "page" to ayah.page,
                                    "juz" to ayah.juz,
                                    "hizbQuarter" to ayah.hizbQuarter
                                ) }
                            ))
                        } catch (error: Exception) {
                            result.error("SURAH_DETAILS_FAILED", error.message, null)
                        }
                    }
                }
            }

            "getNativePreferences" -> {
                pluginScope.launch {
                    try {
                        val saved = LocalPreferencesDataStore(appContext).prefsFlow.first()
                        result.success(
                            mapOf(
                                "languageCode" to saved.localLanguageFallback,
                                "themeMode" to saved.localThemeFallback,
                                "cityName" to saved.guestCityName,
                                "latitude" to saved.guestLatitude,
                                "longitude" to saved.guestLongitude,
                                "calculationMethod" to saved.guestCalculationMethod,
                                "dailyGoalPages" to saved.guestDailyQuranGoalPages,
                                "lastReadSurah" to saved.guestLastReadSurah,
                                "lastReadAyah" to saved.guestLastReadAyah,
                                "tasbihCount" to saved.guestTasbihTotalCount,
                                "notificationsEnabled" to saved.guestNotificationsEnabled
                            )
                        )
                    } catch (error: Exception) {
                        result.error("NATIVE_PREFS_READ_FAILED", error.message, null)
                    }
                }
            }

            "syncNativePreferences" -> {
                pluginScope.launch {
                    try {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                        val preferences = LocalPreferencesDataStore(appContext)
                        val saved = preferences.prefsFlow.first()
                        val language = args["languageCode"] as? String ?: saved.localLanguageFallback
                        val theme = args["themeMode"] as? String ?: saved.localThemeFallback
                        preferences.setLocalLanguageAndTheme(language, theme)
                        preferences.updateGuestProfileFields(
                            cityName = args["cityName"] as? String,
                            latitude = (args["latitude"] as? Number)?.toDouble(),
                            longitude = (args["longitude"] as? Number)?.toDouble(),
                            calculationMethod = args["calculationMethod"] as? String,
                            dailyQuranGoalPages = (args["dailyGoalPages"] as? Number)?.toLong(),
                            lastReadSurah = (args["lastReadSurah"] as? Number)?.toLong(),
                            lastReadAyah = (args["lastReadAyah"] as? Number)?.toLong(),
                            tasbihTotalCount = (args["tasbihCount"] as? Number)?.toLong(),
                            notificationsEnabled = args["notificationsEnabled"] as? Boolean
                        )
                        result.success(true)
                    } catch (error: Exception) {
                        result.error("NATIVE_PREFS_SYNC_FAILED", error.message, null)
                    }
                }
            }

            "getCurrentLocation" -> {
                requestCurrentLocation(result)
            }

            "schedulePrayerReminders" -> {
                val requestedLatitude = call.argument<Double>("latitude")
                val requestedLongitude = call.argument<Double>("longitude")
                val enabled = call.argument<Boolean>("enabled") ?: false

                if (enabled && !hasNotificationPermission()) {
                    result.success(false)
                    return
                }

                pluginScope.launch {
                    try {
                        val preferences = LocalPreferencesDataStore(appContext)
                        val saved = preferences.prefsFlow.first()
                        val latitude = if (enabled) requestedLatitude else saved.guestLatitude
                        val longitude = if (enabled) requestedLongitude else saved.guestLongitude
                        val methodId = call.argument<String>("methodId") ?: saved.guestCalculationMethod
                        val languageCode = call.argument<String>("languageCode") ?: saved.localLanguageFallback

                        if (
                            enabled &&
                            (latitude == null || longitude == null ||
                                !latitude.isFinite() || !longitude.isFinite() ||
                                latitude !in -90.0..90.0 || longitude !in -180.0..180.0)
                        ) {
                            result.success(false)
                            return@launch
                        }

                        // A disabled reminder request still needs valid coordinates for the
                        // scheduler API. Keep the user's saved location when available; otherwise
                        // use Istanbul only as a harmless fallback while cancelling alarms.
                        val safeLatitude = latitude ?: 41.0082
                        val safeLongitude = longitude ?: 28.9784

                        // Persist the selected location and opt-in state so BootRescheduleReceiver
                        // can restore the same prayer alarms after the device restarts.
                        preferences.updateGuestProfileFields(
                            latitude = safeLatitude,
                            longitude = safeLongitude,
                            calculationMethod = methodId,
                            notificationsEnabled = enabled
                        )
                        preferences.setLocalLanguageAndTheme(languageCode, saved.localThemeFallback)

                        val schedule = PrayerCalculator.calculateToday(
                            latitude = safeLatitude,
                            longitude = safeLongitude,
                            method = CalculationMethod.fromId(methodId),
                            calendar = Calendar.getInstance()
                        )
                        PrayerReminderScheduler.scheduleDailyReminders(
                            context = appContext,
                            schedule = schedule,
                            language = AppLanguage.fromCode(languageCode),
                            enabled = enabled,
                            latitude = safeLatitude,
                            longitude = safeLongitude,
                            calculationMethodId = methodId
                        )
                        result.success(true)
                    } catch (error: Exception) {
                        result.error("PRAYER_SCHEDULE_FAILED", error.message, null)
                    }
                }
            }

            "checkPermissions" -> {
                val reqNotif = call.argument<Boolean>("requestNotifications") ?: false
                val reqLoc = call.argument<Boolean>("requestLocation") ?: false
                val act = activity
                val toRequest = buildList {
                    if (reqNotif && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && !hasNotificationPermission()) {
                        add(Manifest.permission.POST_NOTIFICATIONS)
                    }
                    if (reqLoc && !hasLocationPermission()) {
                        add(Manifest.permission.ACCESS_COARSE_LOCATION)
                    }
                }
                if (toRequest.isNotEmpty() && act != null) {
                    pendingPermResult = result
                    ActivityCompat.requestPermissions(act, toRequest.toTypedArray(), REQ_PERMISSIONS)
                } else {
                    result.success(
                        mapOf(
                            "notifications" to hasNotificationPermission(),
                            "location" to hasLocationPermission()
                        )
                    )
                }
            }

            "playQuranAudio" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 1
                val ayahNumber = call.argument<Int>("ayahNumber") ?: 1
                val audioUrl = call.argument<String>("audioUrl").orEmpty()
                val repeatTarget = call.argument<Int>("repeatTarget") ?: 1
                val requestedReciter = call.argument<String>("reciterArabicName")
                val reciter = ReciterOption.entries.firstOrNull {
                    it.arabicName == requestedReciter || it.id == requestedReciter
                } ?: ReciterOption.ALAFASY
                audioPlayer.setReciter(reciter)
                audioPlayer.setRepeatTarget(repeatTarget)
                audioPlayer.playAyah(surahNumber, ayahNumber, audioUrl)
                result.success(null)
            }

            "playQuranSurah" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 1
                val requestedReciter = call.argument<String>("reciterArabicName")
                val reciter = ReciterOption.entries.firstOrNull {
                    it.arabicName == requestedReciter || it.id == requestedReciter
                } ?: ReciterOption.ALAFASY
                val rawAyahs = call.argument<List<Map<*, *>>>("ayahs").orEmpty()
                val queue = rawAyahs.mapNotNull { item ->
                    val ayahNumber = (item["ayahNumber"] as? Number)?.toInt()
                    val audioUrl = item["audioUrl"] as? String
                    if (ayahNumber != null && ayahNumber > 0 && !audioUrl.isNullOrBlank()) {
                        ayahNumber to audioUrl
                    } else null
                }
                if (surahNumber !in 1..114 || queue.isEmpty()) {
                    result.error("INVALID_QURAN_QUEUE", "A valid surah and audio queue are required.", null)
                } else {
                    audioPlayer.setReciter(reciter)
                    audioPlayer.setRepeatTarget(1)
                    audioPlayer.playQueueFrom(surahNumber, queue, 0)
                    result.success(null)
                }
            }

            "toggleQuranAudio" -> {
                audioPlayer.togglePlayPause()
                result.success(null)
            }

            "stopQuranAudio" -> {
                audioPlayer.stop()
                result.success(null)
            }

            "shareContent" -> {
                val title = call.argument<String>("title") ?: "Sakeenah"
                val content = call.argument<String>("content").orEmpty()
                val fileName = call.argument<String>("fileName")
                shareTextOrLocalFile(title, content, fileName)
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun shareTextOrLocalFile(title: String, content: String, fileName: String?) {
        val act = activity ?: return
        val shareIntent = if (!fileName.isNullOrBlank()) {
            val exportDir = File(appContext.filesDir, "exports").apply { mkdirs() }
            val outFile = File(exportDir, fileName).apply { writeText(content) }
            val uri = FileProvider.getUriForFile(appContext, "${appContext.packageName}.fileprovider", outFile)
            Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_SUBJECT, title)
                putExtra(Intent.EXTRA_STREAM, uri)
                putExtra(Intent.EXTRA_TEXT, content)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
        } else {
            Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_SUBJECT, title)
                putExtra(Intent.EXTRA_TEXT, content)
            }
        }
        act.startActivity(Intent.createChooser(shareIntent, title))
    }

    fun onRequestPermissionsResult(requestCode: Int) {
        if (requestCode == REQ_PERMISSIONS) {
            pendingPermResult?.success(
                mapOf(
                    "notifications" to hasNotificationPermission(),
                    "location" to hasLocationPermission()
                )
            )
            pendingPermResult = null
        }
    }

    private fun requestCurrentLocation(result: MethodChannel.Result) {
        if (!hasLocationPermission()) {
            result.error("LOCATION_PERMISSION_REQUIRED", "Location permission is required.", null)
            return
        }

        try {
            val cancellation = CancellationTokenSource()
            LocationServices.getFusedLocationProviderClient(appContext)
                .getCurrentLocation(Priority.PRIORITY_BALANCED_POWER_ACCURACY, cancellation.token)
                .addOnSuccessListener { location ->
                    if (location == null) {
                        result.error("LOCATION_UNAVAILABLE", "The device could not determine a location.", null)
                    } else {
                        result.success(
                            mapOf(
                                "latitude" to location.latitude,
                                "longitude" to location.longitude
                            )
                        )
                    }
                }
                .addOnFailureListener { error ->
                    result.error("LOCATION_ERROR", error.message, null)
                }
        } catch (error: Exception) {
            result.error("LOCATION_ERROR", error.message, null)
        }
    }

    private fun hasNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            appContext,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun hasLocationPermission(): Boolean {
        return ContextCompat.checkSelfPermission(
            appContext,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        pluginScope.cancel()
        methodChannel.setMethodCallHandler(null)
        qiblaChannel.setStreamHandler(null)
        audioStateChannel.setStreamHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    companion object {
        private const val REQ_PERMISSIONS = 7041
    }
}

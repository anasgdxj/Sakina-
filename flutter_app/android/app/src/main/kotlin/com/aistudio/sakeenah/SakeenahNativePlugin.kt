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
import android.location.Criteria
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.example.audio.QuranAudioPlayer
import com.example.audio.ReciterOption
import com.example.core.astro.CalculationMethod
import com.example.core.astro.PrayerCalculator
import com.example.core.i18n.AppLanguage
import com.example.notifications.PrayerReminderScheduler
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
        audioPlayer = QuranAudioPlayer(appContext)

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
            "schedulePrayerReminders" -> {
                val lat = call.argument<Double>("latitude") ?: 21.4225
                val lng = call.argument<Double>("longitude") ?: 39.8262
                val methodId = call.argument<String>("methodId") ?: "UMM_AL_QURA"
                val langCode = call.argument<String>("languageCode") ?: "ar"
                val enabled = call.argument<Boolean>("enabled") ?: true

                if (enabled && !hasNotificationPermission()) {
                    result.success(false)
                    return
                }
                val schedule = PrayerCalculator.calculateToday(
                    latitude = lat,
                    longitude = lng,
                    method = CalculationMethod.fromId(methodId),
                    calendar = Calendar.getInstance()
                )
                PrayerReminderScheduler.scheduleDailyReminders(
                    context = appContext,
                    schedule = schedule,
                    language = AppLanguage.fromCode(langCode),
                    enabled = enabled
                )
                result.success(true)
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

            "getCurrentLocation" -> {
                if (!hasLocationPermission()) {
                    result.success(null)
                    return
                }
                requestCurrentLocation(result)
            }

            "playQuranAudio" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 1
                val ayahNumber = call.argument<Int>("ayahNumber") ?: 1
                val audioUrl = call.argument<String>("audioUrl").orEmpty()
                val repeatTarget = call.argument<Int>("repeatTarget") ?: 1
                audioPlayer.setReciter(ReciterOption.ALAFASY)
                audioPlayer.setRepeatTarget(repeatTarget)
                audioPlayer.playAyah(surahNumber, ayahNumber, audioUrl)
                result.success(null)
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

    private fun requestCurrentLocation(result: MethodChannel.Result) {
        val locationManager = appContext.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val cachedLocation = findRecentLocation(locationManager)
        val criteria = Criteria().apply {
            accuracy = Criteria.ACCURACY_COARSE
            powerRequirement = Criteria.POWER_LOW
        }
        val provider = try {
            locationManager.getBestProvider(criteria, true)
        } catch (_: SecurityException) {
            null
        } ?: run {
            result.success(locationPayload(cachedLocation))
            return
        }

        val handler = Handler(Looper.getMainLooper())
        var completed = false
        lateinit var listener: LocationListener

        fun finish(location: Location?) {
            if (completed) return
            completed = true
            handler.removeCallbacksAndMessages(null)
            try {
                locationManager.removeUpdates(listener)
            } catch (_: SecurityException) {
                // The permission may have been revoked while the request was active.
            } catch (_: IllegalArgumentException) {
                // The listener may already have been removed by the platform.
            }
            result.success(locationPayload(location))
        }

        val timeout = Runnable {
            finish(cachedLocation)
        }

        listener = object : LocationListener {
            override fun onLocationChanged(location: Location) {
                finish(location)
            }

            override fun onProviderEnabled(providerName: String) = Unit

            override fun onProviderDisabled(providerName: String) {
                finish(cachedLocation)
            }

            override fun onStatusChanged(providerName: String?, status: Int, extras: Bundle?) = Unit
        }

        handler.postDelayed(timeout, 12_000L)
        try {
            locationManager.requestSingleUpdate(provider, listener, Looper.getMainLooper())
        } catch (_: SecurityException) {
            finish(cachedLocation)
        } catch (_: IllegalArgumentException) {
            finish(cachedLocation)
        }
    }

    private fun findRecentLocation(locationManager: LocationManager): Location? {
        val now = System.currentTimeMillis()
        val providers = listOf(
            LocationManager.NETWORK_PROVIDER,
            LocationManager.GPS_PROVIDER,
            LocationManager.PASSIVE_PROVIDER
        )
        return providers.mapNotNull { provider ->
            try {
                if (locationManager.isProviderEnabled(provider)) {
                    locationManager.getLastKnownLocation(provider)
                } else {
                    null
                }
            } catch (_: SecurityException) {
                null
            } catch (_: IllegalArgumentException) {
                null
            }
        }.filter { location ->
            location.time > 0L &&
                now - location.time in 0L..(6L * 60L * 60L * 1000L)
        }.maxByOrNull { it.time }
    }

    private fun locationPayload(location: Location?): Map<String, Any>? {
        if (location == null) return null
        val ageMinutes = ((System.currentTimeMillis() - location.time) / 60_000L).coerceAtLeast(0L)
        return mapOf(
            "latitude" to location.latitude,
            "longitude" to location.longitude,
            "accuracyMeters" to location.accuracy.toDouble(),
            "ageMinutes" to ageMinutes,
            "timestampMillis" to location.time
        )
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
        audioPlayer.stop()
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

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
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.example.audio.QuranAudioPlayer
import com.example.audio.QuranAudioRequestPolicy
import com.example.audio.QuranPlaybackService
import com.example.audio.ReciterOption
import com.example.core.astro.CalculationMethod
import com.example.core.astro.PrayerCalculator
import com.example.core.i18n.AppLanguage
import com.example.data.local.LocalPreferencesDataStore
import com.example.notifications.PrayerReminderScheduler
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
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
import kotlinx.coroutines.withContext
import java.io.File
import java.util.Calendar
import java.util.TimeZone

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
            "getCurrentLocation" -> {
                if (!hasLocationPermission()) {
                    result.error(
                        "LOCATION_PERMISSION_REQUIRED",
                        "Approximate location permission is required.",
                        null
                    )
                    return
                }

                val fusedLocationClient = LocationServices.getFusedLocationProviderClient(appContext)

                fun sendLocation(location: android.location.Location?, isLastKnown: Boolean) {
                    if (location == null) {
                        result.error(
                            "LOCATION_UNAVAILABLE",
                            "Android could not provide a current or previously recorded location.",
                            null
                        )
                        return
                    }

                    val latitude = location.latitude
                    val longitude = location.longitude
                    if (!latitude.isFinite() || !longitude.isFinite() ||
                        latitude !in -90.0..90.0 || longitude !in -180.0..180.0
                    ) {
                        result.error(
                            "INVALID_LOCATION",
                            "Android returned coordinates outside valid geographic ranges.",
                            null
                        )
                        return
                    }

                    result.success(
                        mapOf(
                            "latitude" to latitude,
                            "longitude" to longitude,
                            "timeZoneId" to TimeZone.getDefault().id,
                            "isLastKnown" to isLastKnown
                        )
                    )
                }

                fun useLastKnownLocation() {
                    try {
                        fusedLocationClient.lastLocation
                            .addOnSuccessListener { location ->
                                sendLocation(location, true)
                            }
                            .addOnFailureListener { error ->
                                result.error(
                                    "LOCATION_UNAVAILABLE",
                                    error.localizedMessage ?: "Could not read the last known location.",
                                    null
                                )
                            }
                    } catch (error: SecurityException) {
                        result.error(
                            "LOCATION_PERMISSION_REQUIRED",
                            error.localizedMessage ?: "Location permission is required.",
                            null
                        )
                    } catch (error: Exception) {
                        result.error(
                            "LOCATION_UNAVAILABLE",
                            error.localizedMessage ?: "Could not read the last known location.",
                            null
                        )
                    }
                }

                try {
                    fusedLocationClient
                        .getCurrentLocation(Priority.PRIORITY_BALANCED_POWER_ACCURACY, null)
                        .addOnSuccessListener { location ->
                            if (location != null) {
                                sendLocation(location, false)
                            } else {
                                useLastKnownLocation()
                            }
                        }
                        .addOnFailureListener {
                            useLastKnownLocation()
                        }
                } catch (error: SecurityException) {
                    result.error(
                        "LOCATION_PERMISSION_REQUIRED",
                        error.localizedMessage ?: "Location permission is required.",
                        null
                    )
                } catch (error: Exception) {
                    result.error(
                        "LOCATION_UNAVAILABLE",
                        error.localizedMessage ?: "Could not request the current location.",
                        null
                    )
                }
            }

            "calculatePrayerTimes" -> {
                val latitude = call.argument<Double>("latitude")
                val longitude = call.argument<Double>("longitude")
                val methodId = call.argument<String>("methodId")
                val requestedTimeZoneId = call.argument<String>("timeZoneId")
                val usesDeviceTimeZone = call.argument<Boolean>("usesDeviceTimeZone") ?: false
                if (latitude == null || longitude == null || methodId.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENTS", "latitude, longitude and methodId are required", null)
                    return
                }
                if (latitude !in -90.0..90.0 || longitude !in -180.0..180.0) {
                    result.error("INVALID_COORDINATES", "Coordinates are outside valid ranges", null)
                    return
                }
                val timeZoneId = if (usesDeviceTimeZone) {
                    TimeZone.getDefault().id
                } else {
                    requestedTimeZoneId?.takeIf { id ->
                        id.isNotBlank() && TimeZone.getAvailableIDs().contains(id)
                    } ?: run {
                        result.error("INVALID_TIME_ZONE", "A valid IANA time-zone ID is required", null)
                        return
                    }
                }
                val calendar = Calendar.getInstance(TimeZone.getTimeZone(timeZoneId))
                val schedule = PrayerCalculator.calculateToday(
                    latitude = latitude,
                    longitude = longitude,
                    method = CalculationMethod.fromId(methodId),
                    calendar = calendar
                )
                val minutes = mapOf(
                    "FAJR" to schedule.fajrMinutes,
                    "SUNRISE" to schedule.sunriseMinutes,
                    "DHUHR" to schedule.dhuhrMinutes,
                    "ASR" to schedule.asrMinutes,
                    "MAGHRIB" to schedule.maghribMinutes,
                    "ISHA" to schedule.ishaMinutes
                )
                val prayers = minutes.mapValues { (_, value) ->
                    mapOf(
                        "minutes" to value,
                        "time" to PrayerCalculator.formatMinutes(value)
                    )
                }
                result.success(
                    mapOf(
                        "prayers" to prayers,
                        "currentLocalMinutes" to PrayerCalculator.currentMinutesOfDay(calendar),
                        "utcOffsetMinutes" to calendar.timeZone.getOffset(calendar.timeInMillis) / 60_000
                    )
                )
            }

            "schedulePrayerReminders" -> {
                val lat = call.argument<Double>("latitude")
                val lng = call.argument<Double>("longitude")
                val methodId = call.argument<String>("methodId")
                val langCode = call.argument<String>("languageCode") ?: "ar"
                val enabled = call.argument<Boolean>("enabled") ?: true
                val requestedTimeZoneId = call.argument<String>("timeZoneId")
                val usesDeviceTimeZone = call.argument<Boolean>("usesDeviceTimeZone") ?: false
                if (lat == null || lng == null || methodId.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENTS", "latitude, longitude and methodId are required", null)
                    return
                }
                if (lat !in -90.0..90.0 || lng !in -180.0..180.0) {
                    result.error("INVALID_COORDINATES", "Coordinates are outside valid ranges", null)
                    return
                }
                val timeZone = if (usesDeviceTimeZone) {
                    TimeZone.getDefault()
                } else {
                    requestedTimeZoneId?.takeIf { id ->
                        id.isNotBlank() && TimeZone.getAvailableIDs().contains(id)
                    }?.let(TimeZone::getTimeZone) ?: run {
                        result.error("INVALID_TIME_ZONE", "A valid IANA time-zone ID is required", null)
                        return
                    }
                }
                if (enabled && !hasNotificationPermission()) {
                    result.success(false)
                    return
                }
                val calendar = Calendar.getInstance(timeZone)
                val schedule = PrayerCalculator.calculateToday(
                    latitude = lat,
                    longitude = lng,
                    method = CalculationMethod.fromId(methodId),
                    calendar = calendar
                )
                val cityName = call.argument<String>("cityName")
                pluginScope.launch {
                    try {
                        withContext(Dispatchers.IO) {
                            LocalPreferencesDataStore(appContext).updateGuestProfileFields(
                                cityName = cityName,
                                latitude = lat,
                                longitude = lng,
                                calculationMethod = methodId,
                                timeZoneId = timeZone.id,
                                usesDeviceTimeZone = usesDeviceTimeZone,
                                notificationsEnabled = enabled
                            )
                        }
                        PrayerReminderScheduler.scheduleDailyReminders(
                            context = appContext,
                            schedule = schedule,
                            language = AppLanguage.fromCode(langCode),
                            enabled = enabled,
                            timeZone = timeZone
                        )
                        result.success(true)
                    } catch (error: Exception) {
                        result.error(
                            "PRAYER_REMINDER_SCHEDULE_FAILED",
                            error.message ?: "Could not persist prayer reminder settings.",
                            null
                        )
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
                val reciterId = call.argument<String>("reciterId")
                val repeatTarget = call.argument<Int>("repeatTarget") ?: 1
                if (surahNumber !in 1..114 || ayahNumber < 1 || audioUrl.isBlank()) {
                    result.error("INVALID_AUDIO_REQUEST", "A valid surah, ayah and audio URL are required.", null)
                    return
                }
                val reciter = ReciterOption.values().firstOrNull { it.id == reciterId }
                if (reciter == null) {
                    result.error("INVALID_RECITER", "Choose a supported Quran reciter.", null)
                    return
                }
                val expectedUrl = QuranAudioRequestPolicy.expectedUrl(reciter, surahNumber, ayahNumber)
                if (expectedUrl == null || audioUrl != expectedUrl) {
                    result.error("INVALID_AUDIO_SOURCE", "The requested ayah audio URL is not the canonical source for this reciter.", null)
                    return
                }
                audioPlayer.setReciter(reciter)
                audioPlayer.setRepeatTarget(repeatTarget)
                audioPlayer.playAyah(surahNumber, ayahNumber, audioUrl)
                result.success(null)
            }

            "playQuranSurahAudio" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 0
                val reciterId = call.argument<String>("reciterId")
                val repeatTarget = call.argument<Int>("repeatTarget") ?: 1
                val rawRows = call.argument<List<*>>("ayahs")
                if (surahNumber !in 1..114 || rawRows.isNullOrEmpty()) {
                    result.error("INVALID_SURAH_AUDIO_REQUEST", "A surah and its complete ayah list are required.", null)
                    return
                }
                val reciter = ReciterOption.values().firstOrNull { it.id == reciterId }
                if (reciter == null) {
                    result.error("INVALID_RECITER", "Choose a supported Quran reciter.", null)
                    return
                }

                val ayahNumbers = mutableListOf<Int>()
                val globalAyahNumbers = mutableListOf<Int>()
                for (rawRow in rawRows) {
                    val row = rawRow as? Map<*, *>
                    val ayahNumber = (row?.get("ayahNumber") as? Number)?.toInt()
                    val globalAyahNumber = (row?.get("globalNumber") as? Number)?.toInt()
                    if (ayahNumber == null || globalAyahNumber == null) {
                        result.error("INVALID_SURAH_AUDIO_QUEUE", "The ayah queue contains an invalid entry.", null)
                        return
                    }
                    ayahNumbers += ayahNumber
                    globalAyahNumbers += globalAyahNumber
                }

                val queue = QuranAudioRequestPolicy.expectedSurahQueue(
                    reciter = reciter,
                    surahNumber = surahNumber,
                    requestedAyahNumbers = ayahNumbers,
                    requestedGlobalAyahNumbers = globalAyahNumbers
                )
                if (queue == null) {
                    result.error("INVALID_SURAH_AUDIO_QUEUE", "The ayah list is incomplete, out of order, or does not match the selected surah.", null)
                    return
                }

                audioPlayer.setReciter(reciter)
                audioPlayer.setRepeatTarget(repeatTarget)
                audioPlayer.playQueueFrom(surahNumber, queue, startIndex = 0)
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
        QuranPlaybackService.activeToggleHandler = null
        QuranPlaybackService.activeStopHandler = null
        QuranPlaybackService.activeServiceErrorHandler = null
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

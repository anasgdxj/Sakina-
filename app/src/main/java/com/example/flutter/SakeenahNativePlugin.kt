package com.example.flutter

import android.Manifest
import android.app.NotificationManager
import android.app.AppOpsManager
import android.annotation.SuppressLint
import android.location.Location
import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Context
import android.location.LocationManager
import kotlinx.coroutines.withTimeoutOrNull
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.content.pm.PackageManager
import androidx.credentials.CredentialManager
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.exceptions.GetCredentialCancellationException
import com.example.R
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential.Companion.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
import com.google.firebase.Firebase
import com.google.firebase.auth.GoogleAuthProvider
import com.google.firebase.auth.auth
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.google.android.gms.tasks.CancellationTokenSource
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.GeomagneticField
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.example.audio.AmbientSoundEngine
import com.example.audio.FloatingAdhkarOverlayService
import com.example.data.local.AthkarOverlayStylesCatalog
import com.example.audio.AmbientSoundscape
import com.example.audio.QuranAudioDownloadManager
import com.example.audio.QuranAudioDownloadProgress
import com.example.audio.QuranAudioPlayer
import com.example.audio.QuranPlaybackService
import com.example.audio.ReciterOption
import com.example.audio.QuranAudioRequestPolicy
import com.example.core.astro.CalculationMethod
import com.example.core.astro.HijriLunarEngine
import com.example.core.astro.PrayerCalculator
import com.example.core.i18n.AppLanguage
import com.example.core.haptics.SmartHapticEngine
import com.example.data.local.LocalPreferencesDataStore
import com.example.data.local.LegacyNoorArchive
import com.example.data.local.LegacyNoorDataImporter
import com.example.data.local.LocalDataBackupRepository
import com.example.data.local.LocalJournalEntryEntity
import com.example.data.local.SakeenahDatabase
import com.example.data.local.SakeenahSeedSurahs
import com.example.data.model.HabitLog
import com.example.data.repository.GuestLocalRepository
import com.example.data.repository.IslamicAssistantRepository
import com.example.data.repository.QuranRepository
import com.example.data.update.SakeenahAppUpdateManager
import com.example.notifications.PrayerReminderScheduler
import com.example.widgets.TasbihAppWidgetProvider
import com.example.widgets.QuranHomeWidgetProvider
import com.example.widgets.AdhkarHomeWidgetProvider
import com.example.icons.SakeenahAppIconManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry.ActivityResultListener
import io.flutter.plugin.common.PluginRegistry.NewIntentListener
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * ملحق Kotlin المخصص فقط لوظائف أندرويد الأصلية:
 * 1. قنوات إشعارات ومنبهات الصلوات الخمس (AlarmManager + BootRescheduleReceiver).
 * 2. خدمة التشغيل الصوتي بالخلفية وإدارة AudioFocusRequest.
 * 3. بث مستشعر القبلة الفوري (TYPE_ROTATION_VECTOR) عبر EventChannel.
 * 4. صلاحيات أندرويد ومشاركة الملفات المحلية بأمان عبر FileProvider.
 */
private fun usageAccessGranted(context: Context): Boolean {
    return runCatching {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        appOps.checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            android.os.Process.myUid(),
            context.packageName
        ) == AppOpsManager.MODE_ALLOWED
    }.getOrDefault(false)
}

class SakeenahNativePlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    ActivityResultListener,
    NewIntentListener {

    private lateinit var appContext: Context
    private lateinit var methodChannel: MethodChannel
    private lateinit var qiblaChannel: EventChannel
    private lateinit var audioStateChannel: EventChannel
    private lateinit var audioDownloadChannel: EventChannel
    private lateinit var ambientSoundChannel: EventChannel
    private lateinit var assistantChannel: EventChannel
    private lateinit var shortcutChannel: EventChannel
    private lateinit var audioPlayer: QuranAudioPlayer
    private lateinit var ambientSoundEngine: AmbientSoundEngine
    private lateinit var audioDownloadManager: QuranAudioDownloadManager
    private lateinit var appUpdateManager: SakeenahAppUpdateManager

    private var activity: Activity? = null
    private var pendingPermResult: MethodChannel.Result? = null
    private val pluginScope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var audioStreamJob: Job? = null
    private var ambientSoundStreamJob: Job? = null
    private var audioDownloadJob: Job? = null
    private var audioDownloadSink: EventChannel.EventSink? = null
    private var assistantEventSink: EventChannel.EventSink? = null
    private var shortcutEventSink: EventChannel.EventSink? = null
    private var assistantJob: Job? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var pendingDocumentResult: MethodChannel.Result? = null
    private var pendingDocumentOperation: String? = null
    private var pendingBackupExportJson: String? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        audioPlayer = QuranAudioPlayer(appContext)
        ambientSoundEngine = AmbientSoundEngine(pluginScope)
        audioDownloadManager = QuranAudioDownloadManager(appContext)
        appUpdateManager = SakeenahAppUpdateManager(appContext)

        methodChannel = MethodChannel(binding.binaryMessenger, "com.aistudio.sakeenah/native")
        methodChannel.setMethodCallHandler(this)

        shortcutChannel = EventChannel(binding.binaryMessenger, "com.aistudio.sakeenah/shortcut_events")
        shortcutChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                shortcutEventSink = events
            }

            override fun onCancel(arguments: Any?) {
                shortcutEventSink = null
            }
        })
        configureHomeScreenShortcuts()

        qiblaChannel = EventChannel(binding.binaryMessenger, "com.aistudio.sakeenah/qibla_azimuth")
        qiblaChannel.setStreamHandler(object : EventChannel.StreamHandler {
            private var sensorManager: SensorManager? = null
            private var listener: SensorEventListener? = null

            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                val coordinates = QiblaLocationPolicy.parse(arguments)
                if (coordinates == null) {
                    events.error(
                        "QIBLA_LOCATION_REQUIRED",
                        "Select a saved city or current location before using the Qibla compass.",
                        null
                    )
                    return
                }

                val sm = appContext.getSystemService(Context.SENSOR_SERVICE) as SensorManager
                val sensor = sm.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
                if (sensor == null) {
                    events.error(
                        "QIBLA_SENSOR_UNAVAILABLE",
                        "This device does not provide a rotation-vector sensor.",
                        null
                    )
                    return
                }

                val geomagneticField = GeomagneticField(
                    coordinates.latitude,
                    coordinates.longitude,
                    coordinates.altitude,
                    System.currentTimeMillis()
                )
                val declination = geomagneticField.declination.toDouble()
                val matrix = FloatArray(9)
                val orientation = FloatArray(3)
                val l = object : SensorEventListener {
                    override fun onSensorChanged(event: SensorEvent) {
                        SensorManager.getRotationMatrixFromVector(matrix, event.values)
                        SensorManager.getOrientation(matrix, orientation)
                        val magneticAzimuth = Math.toDegrees(orientation[0].toDouble())
                        val trueAzimuth = (magneticAzimuth + declination + 360.0) % 360.0
                        events.success(trueAzimuth)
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
                sensorManager = null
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
                                "errorMessage" to s.errorMessage,
                                "recitationTimerMode" to s.recitationTimerMode,
                                "recitationTimerDurationMinutes" to s.recitationTimerDurationMinutes,
                                "recitationTimerDeadlineElapsedMs" to s.recitationTimerDeadlineElapsedMs,
                                "recitationTimerSurahNumber" to s.recitationTimerSurahNumber,
                                "recitationTimerFinalAyahNumber" to s.recitationTimerFinalAyahNumber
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

        ambientSoundChannel = EventChannel(binding.binaryMessenger, "com.aistudio.sakeenah/ambient_sound")
        ambientSoundChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                ambientSoundStreamJob?.cancel()
                ambientSoundStreamJob = pluginScope.launch {
                    ambientSoundEngine.state.collectLatest { state ->
                        events.success(
                            mapOf(
                                "isMuted" to state.isMuted,
                                "isPlaying" to state.isPlaying,
                                "soundscape" to state.soundscape.name
                            )
                        )
                    }
                }
            }

            override fun onCancel(arguments: Any?) {
                ambientSoundStreamJob?.cancel()
                ambientSoundStreamJob = null
            }
        })

        assistantChannel = EventChannel(binding.binaryMessenger, "com.aistudio.sakeenah/assistant_stream")
        assistantChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                assistantEventSink = events
            }

            override fun onCancel(arguments: Any?) {
                assistantEventSink = null
            }
        })

        registerAudioDownloadChannel(binding.binaryMessenger)
    }

    private fun registerAudioDownloadChannel(binaryMessenger: BinaryMessenger) {
        val channel = EventChannel(binaryMessenger, "com.aistudio.sakeenah/audio_download")
        audioDownloadChannel = channel
        channel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                audioDownloadSink = events
            }

            override fun onCancel(arguments: Any?) {
                audioDownloadSink = null
            }
        })
    }

    private val plusService by lazy { com.example.plus.PlusService(appContext) }

    private fun handlePlusCall(call: MethodCall, result: MethodChannel.Result) {
        pluginScope.launch {
            try {
                val host = activity
                val payload: Map<String, Any?> = when (call.method) {
                    "plusOverview" -> plusService.overview()
                    "plusPurchasePlay" -> plusService.purchasePlay(
                        host ?: throw com.example.plus.PlusException("NO_ACTIVITY", "The app screen is not available."),
                        call.argument<String>("planCode").orEmpty()
                    )
                    "plusRestorePlay" -> plusService.restorePlay()
                    "plusStartCheckout" -> plusService.startHostedCheckout(
                        host ?: throw com.example.plus.PlusException("NO_ACTIVITY", "The app screen is not available."),
                        call.argument<String>("planCode").orEmpty(),
                        call.argument<String>("currency")
                    )
                    "plusRedeemCode" -> plusService.redeem(call.argument<String>("code").orEmpty())
                    "plusManualRequest" -> plusService.manualRequest(
                        call.argument<String>("optionId").orEmpty(),
                        call.argument<String>("planCode").orEmpty(),
                        call.argument<String>("reference").orEmpty(),
                        call.argument<String>("note").orEmpty()
                    )
                    "plusInstallSource" -> mapOf("installSource" to if (plusService.isPlayInstall()) "play" else "external")
                    else -> {
                        result.notImplemented()
                        return@launch
                    }
                }
                result.success(payload)
            } catch (error: com.example.plus.PlusException) {
                result.error(error.code, error.message, null)
            } catch (error: Exception) {
                result.error("PLUS_FAILED", error.localizedMessage ?: "Sakeenah Plus is temporarily unavailable.", null)
            }
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method.startsWith("plus")) {
            handlePlusCall(call, result)
            return
        }
        when (call.method) {
            "ensureLegacyNoorDataMigrated" -> {
                pluginScope.launch {
                    try {
                        val archive = LegacyNoorArchive.archiveIfNeeded(appContext).getOrThrow()
                        val database = SakeenahDatabase.getInstance(appContext)
                        database.ensureSeeded()
                        val report = LegacyNoorDataImporter.importIfNeeded(
                            context = appContext,
                            archiveDirectory = File(archive.archiveDirectory),
                            database = database,
                            preferencesStore = LocalPreferencesDataStore(appContext)
                        ).getOrThrow()
                        result.success(
                            mapOf(
                                "status" to "complete",
                                "alreadyArchived" to archive.alreadyArchived,
                                "alreadyImported" to report.alreadyImported,
                                "legacyTables" to archive.databaseTables,
                                "legacyRows" to archive.databaseRows,
                                "preferenceEntries" to archive.preferenceEntries,
                                "journalEntries" to report.journalEntries,
                                "wirdCompletions" to report.dailyWirdCompletions,
                                "knowledgeBookmarks" to report.knowledgeBookmarks,
                                "tafsirCacheEntries" to report.tafsirCacheEntries,
                                "quranBookmarks" to report.bookmarkedAyahs,
                                "unknownTables" to report.unknownTableRowCounts
                            )
                        )
                    } catch (error: Exception) {
                        result.error(
                            "NOOR_DATA_MIGRATION_FAILED",
                            error.localizedMessage ?: "The verified Noor data archive could not be imported.",
                            null
                        )
                    }
                }
            }

            "exportLocalDataBackupSnapshot" -> {
                pluginScope.launch {
                    try {
                        val repository = LocalDataBackupRepository(SakeenahDatabase.getInstance(appContext))
                        result.success(repository.exportSnapshot())
                    } catch (error: Exception) {
                        result.error(
                            "LOCAL_BACKUP_EXPORT_FAILED",
                            error.localizedMessage ?: "Unable to export local worship data.",
                            null
                        )
                    }
                }
            }

            "restoreLocalDataBackupSnapshot" -> {
                val snapshot = call.argument<Map<*, *>>("snapshot")
                val quranBookmarks = call.argument<List<*>>("quranBookmarks") ?: emptyList<Any>()
                if (snapshot == null) {
                    result.error(
                        "LOCAL_BACKUP_INVALID",
                        "The local backup snapshot is missing.",
                        null
                    )
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = LocalDataBackupRepository(SakeenahDatabase.getInstance(appContext))
                        result.success(repository.restoreSnapshot(snapshot, quranBookmarks))
                    } catch (error: IllegalArgumentException) {
                        result.error(
                            "LOCAL_BACKUP_INVALID",
                            error.localizedMessage ?: "The local backup data is invalid.",
                            null
                        )
                    } catch (error: Exception) {
                        result.error(
                            "LOCAL_BACKUP_RESTORE_FAILED",
                            error.localizedMessage ?: "Unable to merge local worship data.",
                            null
                        )
                    }
                }
            }

            "getQuranReciterPreference" -> {
                pluginScope.launch {
                    try {
                        result.success(LocalPreferencesDataStore(appContext).reciterPreferenceSnapshot())
                    } catch (error: Exception) {
                        result.error(
                            "QURAN_RECITER_READ_FAILED",
                            error.localizedMessage ?: "Unable to read the saved Quran reciter.",
                            null
                        )
                    }
                }
            }

            "setQuranReciterPreference" -> {
                val reciterId = call.argument<String>("reciterId")?.trim().orEmpty()
                if (reciterId.isBlank() || reciterId.length > 64) {
                    result.error("INVALID_QURAN_RECITER", "A supported Quran reciter is required.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        result.success(LocalPreferencesDataStore(appContext).saveReciterPreference(reciterId))
                    } catch (error: IllegalArgumentException) {
                        result.error("INVALID_QURAN_RECITER", error.localizedMessage, null)
                    } catch (error: Exception) {
                        result.error(
                            "QURAN_RECITER_SAVE_FAILED",
                            error.localizedMessage ?: "Unable to save the Quran reciter.",
                            null
                        )
                    }
                }
            }

            "getLocalJournalEntries" -> {
                pluginScope.launch {
                    try {
                        val entries = SakeenahDatabase.getInstance(appContext)
                            .sakeenahDao()
                            .getLocalJournalEntries()
                            .map { entry ->
                                mapOf(
                                    "id" to entry.id,
                                    "title" to entry.title,
                                    "body" to entry.body,
                                    "moodKey" to entry.moodKey,
                                    "hijriDate" to entry.hijriDate,
                                    "createdAtMillis" to entry.createdAtMillis
                                )
                            }
                        result.success(entries)
                    } catch (error: Exception) {
                        result.error(
                            "LOCAL_JOURNAL_READ_FAILED",
                            error.localizedMessage ?: "Unable to load your private journal.",
                            null
                        )
                    }
                }
            }

            "saveLocalJournalEntry" -> {
                val id = call.argument<String>("id")?.trim().orEmpty()
                val title = call.argument<String>("title")?.trim().orEmpty()
                val body = call.argument<String>("body")?.trim().orEmpty()
                val moodKey = call.argument<String>("moodKey")?.trim().orEmpty()
                val hijriDate = call.argument<String>("hijriDate")?.trim().orEmpty()
                val createdAtMillis = call.argument<Number>("createdAtMillis")?.toLong() ?: 0L
                if (id.isBlank() || id.length > 80 ||
                    title.isBlank() || title.length > 120 ||
                    body.isBlank() || body.length > 12000 ||
                    moodKey !in setOf("gratitude", "reflection", "dua", "goal") ||
                    hijriDate.length > 48 || createdAtMillis <= 0L
                ) {
                    result.error(
                        "INVALID_LOCAL_JOURNAL_ENTRY",
                        "The journal entry is invalid or exceeds the supported limits.",
                        null
                    )
                    return
                }
                pluginScope.launch {
                    try {
                        val entry = LocalJournalEntryEntity(
                            id = id,
                            title = title,
                            body = body,
                            moodKey = moodKey,
                            hijriDate = hijriDate,
                            createdAtMillis = createdAtMillis
                        )
                        SakeenahDatabase.getInstance(appContext)
                            .sakeenahDao()
                            .upsertLocalJournalEntry(entry)
                        result.success(
                            mapOf(
                                "id" to entry.id,
                                "title" to entry.title,
                                "body" to entry.body,
                                "moodKey" to entry.moodKey,
                                "hijriDate" to entry.hijriDate,
                                "createdAtMillis" to entry.createdAtMillis
                            )
                        )
                    } catch (error: Exception) {
                        result.error(
                            "LOCAL_JOURNAL_SAVE_FAILED",
                            error.localizedMessage ?: "Unable to save your private journal.",
                            null
                        )
                    }
                }
            }

            "deleteLocalJournalEntry" -> {
                val id = call.argument<String>("id")?.trim().orEmpty()
                if (id.isBlank() || id.length > 80) {
                    result.error("INVALID_LOCAL_JOURNAL_ID", "A valid journal entry ID is required.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val dao = SakeenahDatabase.getInstance(appContext).sakeenahDao()
                        dao.deleteLocalJournalEntry(id)
                        val stillExists = dao.getLocalJournalEntries().any { it.id == id }
                        result.success(!stillExists)
                    } catch (error: Exception) {
                        result.error(
                            "LOCAL_JOURNAL_DELETE_FAILED",
                            error.localizedMessage ?: "Unable to delete your private journal entry.",
                            null
                        )
                    }
                }
            }

            "getHifzProgress" -> {
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        result.success(hifzProgressToMaps(repository))
                    } catch (error: Exception) {
                        result.error("HIFZ_READ_FAILED", error.localizedMessage ?: "Unable to load memorization progress.", null)
                    }
                }
            }

            "updateAyahHifzMastery" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 0
                val ayahNumber = call.argument<Int>("ayahNumber") ?: 0
                val level = call.argument<String>("level").orEmpty()
                if (surahNumber !in 1..114 || ayahNumber !in 1..286 ||
                    level !in setOf("NEW", "REVIEWING", "MASTERED")) {
                    result.error("INVALID_HIFZ_UPDATE", "The memorization update is invalid.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        repository.updateHifzMastery(surahNumber, ayahNumber, level)
                        result.success(hifzProgressToMaps(repository))
                    } catch (error: Exception) {
                        result.error("HIFZ_UPDATE_FAILED", error.localizedMessage ?: "Unable to update memorization progress.", null)
                    }
                }
            }

            "getCustomDhikrs" -> {
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        result.success(customDhikrsToMaps(repository))
                    } catch (error: Exception) {
                        result.error("CUSTOM_DHIKR_READ_FAILED", error.localizedMessage ?: "Unable to load custom adhkar.", null)
                    }
                }
            }

            "addCustomDhikr" -> {
                val text = call.argument<String>("arabicText")?.trim().orEmpty()
                val source = call.argument<String>("sourceNote").orEmpty().trim()
                val target = call.argument<Int>("targetCount") ?: 33
                if (text.isEmpty() || text.length > 400 || source.length > 200 || target !in 1..10000) {
                    result.error("INVALID_CUSTOM_DHIKR", "Enter text up to 400 characters, source up to 200 characters and a target from 1 to 10,000.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        repository.addCustomDhikr(text, source, target)
                        result.success(customDhikrsToMaps(repository))
                    } catch (error: Exception) {
                        result.error("CUSTOM_DHIKR_ADD_FAILED", error.localizedMessage ?: "Unable to save this dhikr.", null)
                    }
                }
            }

            "incrementCustomDhikr" -> {
                val id = call.argument<String>("id")?.trim().orEmpty()
                if (id.isBlank() || id.length > 80) {
                    result.error("INVALID_CUSTOM_DHIKR_ID", "The requested custom dhikr is invalid.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        val current = repository.observeCustomDhikrs().first().firstOrNull { it.id == id }
                            ?: throw IllegalArgumentException("This custom dhikr no longer exists.")
                        if (current.currentCount < Long.MAX_VALUE) {
                            repository.updateCustomDhikrCount(id, current.currentCount + 1L)
                        }
                        result.success(customDhikrsToMaps(repository))
                    } catch (error: Exception) {
                        result.error("CUSTOM_DHIKR_INCREMENT_FAILED", error.localizedMessage ?: "Unable to increment this dhikr.", null)
                    }
                }
            }

            "deleteCustomDhikr" -> {
                val id = call.argument<String>("id")?.trim().orEmpty()
                if (id.isBlank() || id.length > 80) {
                    result.error("INVALID_CUSTOM_DHIKR_ID", "The requested custom dhikr is invalid.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        repository.deleteCustomDhikr(id)
                        result.success(customDhikrsToMaps(repository))
                    } catch (error: Exception) {
                        result.error("CUSTOM_DHIKR_DELETE_FAILED", error.localizedMessage ?: "Unable to delete this dhikr.", null)
                    }
                }
            }

            "getQuranBookmarks" -> {
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        val bookmarks = repository.observeBookmarks().first()
                            .filter {
                                it.itemType.equals("AYAH", ignoreCase = true) ||
                                    it.itemType.equals("QURAN_AYAH", ignoreCase = true)
                            }
                            .mapNotNull { item ->
                                item.referenceId.trim().takeIf { it.matches(Regex("\\d{1,3}:\\d{1,3}")) }
                            }
                            .distinct()
                        result.success(bookmarks)
                    } catch (error: Exception) {
                        result.error(
                            "QURAN_BOOKMARK_READ_FAILED",
                            error.localizedMessage ?: "Unable to load saved Quran bookmarks.",
                            null
                        )
                    }
                }
            }

            "setQuranBookmark" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 0
                val ayahNumber = call.argument<Int>("ayahNumber") ?: 0
                val shouldSave = call.argument<Boolean>("saved") ?: false
                if (surahNumber !in 1..114 || ayahNumber !in 1..286) {
                    result.error("INVALID_QURAN_BOOKMARK", "A valid surah and ayah are required.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        val referenceId = "$surahNumber:$ayahNumber"
                        val existing = repository.observeBookmarks().first().filter {
                            it.itemType.equals("AYAH", ignoreCase = true) && it.referenceId == referenceId
                        }
                        if (shouldSave && existing.isEmpty()) {
                            repository.addBookmark(
                                itemType = "AYAH",
                                title = "سورة $surahNumber",
                                subtitle = "آية $ayahNumber",
                                surahNumber = surahNumber,
                                ayahNumber = ayahNumber,
                                referenceId = referenceId,
                                note = null
                            )
                        } else if (!shouldSave && existing.isNotEmpty()) {
                            existing.forEach { repository.deleteBookmark(it.id) }
                        }
                        result.success(shouldSave)
                    } catch (error: Exception) {
                        result.error(
                            "QURAN_BOOKMARK_SAVE_FAILED",
                            error.localizedMessage ?: "Unable to update this Quran bookmark.",
                            null
                        )
                    }
                }
            }

            "getDhikrBookmarks" -> {
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        result.success(dhikrBookmarksToMaps(repository))
                    } catch (error: Exception) {
                        result.error("DHIKR_BOOKMARK_READ_FAILED", error.localizedMessage ?: "Unable to load saved adhkar.", null)
                    }
                }
            }

            "addDhikrBookmark" -> {
                val referenceId = call.argument<String>("referenceId")?.trim().orEmpty()
                val title = call.argument<String>("title")?.trim().orEmpty()
                val subtitle = call.argument<String>("subtitle")?.trim().orEmpty()
                if (referenceId.isBlank() || referenceId.length > 100 || title.isBlank() || title.length > 150) {
                    result.error("INVALID_DHIKR_BOOKMARK", "The requested saved dhikr is invalid.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        val alreadySaved = repository.observeBookmarks().first().any {
                            it.itemType == "DHIKR" && it.referenceId == referenceId
                        }
                        if (!alreadySaved) {
                            repository.addBookmark(
                                itemType = "DHIKR",
                                title = title,
                                subtitle = subtitle.take(200),
                                surahNumber = 0,
                                ayahNumber = 0,
                                referenceId = referenceId,
                                note = null
                            )
                        }
                        result.success(dhikrBookmarksToMaps(repository))
                    } catch (error: Exception) {
                        result.error("DHIKR_BOOKMARK_ADD_FAILED", error.localizedMessage ?: "Unable to save this dhikr.", null)
                    }
                }
            }

            "deleteDhikrBookmark" -> {
                val id = call.argument<String>("id")?.trim().orEmpty()
                if (id.isBlank() || id.length > 80) {
                    result.error("INVALID_DHIKR_BOOKMARK_ID", "The requested saved dhikr is invalid.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        repository.deleteBookmark(id)
                        result.success(dhikrBookmarksToMaps(repository))
                    } catch (error: Exception) {
                        result.error("DHIKR_BOOKMARK_DELETE_FAILED", error.localizedMessage ?: "Unable to remove this saved dhikr.", null)
                    }
                }
            }

            "refreshHomeWidgets" -> {
                TasbihAppWidgetProvider.updateAll(appContext)
                QuranHomeWidgetProvider.updateAll(appContext)
                AdhkarHomeWidgetProvider.updateAll(appContext)
                result.success(true)
            }
            "pinHomeWidget" -> {
                val kind = call.argument<String>("kind").orEmpty()
                val provider = when (kind) {
                    "quran" -> QuranHomeWidgetProvider::class.java
                    "adhkar" -> AdhkarHomeWidgetProvider::class.java
                    else -> {
                        result.error("INVALID_WIDGET_KIND", "Choose the Quran or adhkar widget.", null)
                        return
                    }
                }
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                    result.success(false)
                } else {
                    val manager = AppWidgetManager.getInstance(appContext)
                    val requested = manager.isRequestPinAppWidgetSupported &&
                        manager.requestPinAppWidget(android.content.ComponentName(appContext, provider), null, null)
                    result.success(requested)
                }
            }
            "getAppIconStyle" -> result.success(SakeenahAppIconManager.currentStyleId(appContext))
            "setAppIconStyle" -> result.success(SakeenahAppIconManager.applyStyle(appContext, call.argument<String>("styleId").orEmpty()))
            "getFloatingAdhkarStatus" -> {
                result.success(
                    mapOf(
                        "permissionGranted" to (Build.VERSION.SDK_INT < Build.VERSION_CODES.M || Settings.canDrawOverlays(appContext)),
                        "usageAccessGranted" to usageAccessGranted(appContext),
                        "running" to FloatingAdhkarOverlayService.isRunning
                    )
                )
            }
            "getFloatingAdhkarStats" -> {
                pluginScope.launch {
                    try {
                        result.success(LocalPreferencesDataStore(appContext).floatingAdhkarStatsSnapshot())
                    } catch (error: Exception) {
                        result.error("FLOATING_ADHKAR_STATS_FAILED", error.localizedMessage ?: "Unable to load floating dhikr statistics.", null)
                    }
                }
            }
            "incrementFloatingAdhkarCount" -> {
                pluginScope.launch {
                    try {
                        result.success(LocalPreferencesDataStore(appContext).incrementFloatingAdhkarCount())
                        TasbihAppWidgetProvider.updateAll(appContext)
                    } catch (error: Exception) {
                        result.error("FLOATING_ADHKAR_COUNT_FAILED", error.localizedMessage ?: "Unable to save the floating dhikr count.", null)
                    }
                }
            }
            "getFloatingAdhkarStyles" -> {
                result.success(
                    AthkarOverlayStylesCatalog.allStyles.map { style ->
                        mapOf(
                            "id" to style.id,
                            "nameAr" to style.nameAr,
                            "descriptionAr" to style.descriptionAr,
                            "category" to style.category.titleArabic,
                            "position" to style.position.labelArabic,
                            "shape" to style.shapeType.labelArabic,
                            "animation" to style.animationType.name
                        )
                    }
                )
            }
            "getFloatingAdhkarSettings" -> {
                pluginScope.launch {
                    try {
                        val settings = LocalPreferencesDataStore(appContext).overlaySettingsFlow.first()
                        result.success(
                            mapOf(
                                "selectedStyleId" to settings.selectedStyleId,
                                "opacity" to settings.opacity,
                                "fontSizeSp" to settings.fontSizeSp,
                                "autoDismissSeconds" to settings.autoDismissSeconds,
                                "repeatIntervalSeconds" to settings.repeatIntervalSeconds,
                                "repeatIntervalMinutes" to settings.repeatIntervalMinutes,
                                "hapticEnabled" to settings.hapticEnabled,
                                "animationPreset" to settings.animationPreset,
                                "passThroughEnabled" to settings.passThroughEnabled,
                                "autoSpeak" to settings.autoSpeak,
                                "quietHoursEnabled" to settings.quietHoursEnabled,
                                "quietHoursStartMinute" to settings.quietHoursStartMinute,
                                "quietHoursEndMinute" to settings.quietHoursEndMinute,
                                "pauseGames" to settings.pauseGames,
                                "pauseVideo" to settings.pauseVideo,
                                "pauseCamera" to settings.pauseCamera
                            )
                        )
                    } catch (error: Exception) {
                        result.error("OVERLAY_SETTINGS_READ_FAILED", error.localizedMessage ?: "Unable to load overlay settings.", null)
                    }
                }
            }
            "updateFloatingAdhkarSettings" -> {
                pluginScope.launch {
                    try {
                        val store = LocalPreferencesDataStore(appContext)
                        val currentSettings = store.overlaySettingsFlow.first()
                        val requestedStyleId = call.argument<Int>("selectedStyleId")
                        if (requestedStyleId != null) {
                            val isPlusActive = requestedStyleId > FloatingAdhkarAccessPolicy.MAX_FREE_STYLES &&
                                plusService.isPlusActive()
                            if (!FloatingAdhkarAccessPolicy.isStyleAllowed(requestedStyleId, isPlusActive)) {
                                result.error(
                                    "PLUS_REQUIRED",
                                    "Floating overlay styles 9–30 require an active Sakeenah Plus membership.",
                                    null
                                )
                                return@launch
                            }
                        }
                        val updated = currentSettings.copy(
                            selectedStyleId = requestedStyleId ?: currentSettings.selectedStyleId,
                            opacity = call.argument<Double>("opacity")?.toFloat() ?: currentSettings.opacity,
                            fontSizeSp = call.argument<Double>("fontSizeSp")?.toFloat() ?: currentSettings.fontSizeSp,
                            autoDismissSeconds = call.argument<Int>("autoDismissSeconds") ?: currentSettings.autoDismissSeconds,
                            repeatIntervalSeconds = call.argument<Int>("repeatIntervalSeconds") ?: currentSettings.repeatIntervalSeconds,
                            repeatIntervalMinutes = call.argument<Int>("repeatIntervalMinutes") ?: currentSettings.repeatIntervalMinutes,
                            hapticEnabled = call.argument<Boolean>("hapticEnabled") ?: currentSettings.hapticEnabled,
                            animationPreset = call.argument<String>("animationPreset") ?: currentSettings.animationPreset,
                            passThroughEnabled = call.argument<Boolean>("passThroughEnabled") ?: currentSettings.passThroughEnabled,
                            autoSpeak = call.argument<Boolean>("autoSpeak") ?: currentSettings.autoSpeak,
                            quietHoursEnabled = call.argument<Boolean>("quietHoursEnabled") ?: currentSettings.quietHoursEnabled,
                            quietHoursStartMinute = call.argument<Int>("quietHoursStartMinute") ?: currentSettings.quietHoursStartMinute,
                            quietHoursEndMinute = call.argument<Int>("quietHoursEndMinute") ?: currentSettings.quietHoursEndMinute,
                            pauseGames = call.argument<Boolean>("pauseGames") ?: currentSettings.pauseGames,
                            pauseVideo = call.argument<Boolean>("pauseVideo") ?: currentSettings.pauseVideo,
                            pauseCamera = call.argument<Boolean>("pauseCamera") ?: currentSettings.pauseCamera
                        )
                        store.updateOverlaySettings(updated)
                        val saved = store.overlaySettingsFlow.first()
                        result.success(
                            mapOf(
                                "selectedStyleId" to saved.selectedStyleId,
                                "opacity" to saved.opacity,
                                "fontSizeSp" to saved.fontSizeSp,
                                "autoDismissSeconds" to saved.autoDismissSeconds,
                                "repeatIntervalSeconds" to saved.repeatIntervalSeconds,
                                "repeatIntervalMinutes" to saved.repeatIntervalMinutes,
                                "hapticEnabled" to saved.hapticEnabled,
                                "animationPreset" to saved.animationPreset,
                                "passThroughEnabled" to saved.passThroughEnabled,
                                "autoSpeak" to saved.autoSpeak,
                                "quietHoursEnabled" to saved.quietHoursEnabled,
                                "quietHoursStartMinute" to saved.quietHoursStartMinute,
                                "quietHoursEndMinute" to saved.quietHoursEndMinute,
                                "pauseGames" to saved.pauseGames,
                                "pauseVideo" to saved.pauseVideo,
                                "pauseCamera" to saved.pauseCamera
                            )
                        )
                    } catch (error: Exception) {
                        result.error("OVERLAY_SETTINGS_WRITE_FAILED", error.localizedMessage ?: "Unable to save overlay settings.", null)
                    }
                }
            }
            "openUsageAccessSettings" -> {
                try {
                    val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    val hostActivity = activity
                    if (hostActivity != null) {
                        hostActivity.startActivity(intent)
                    } else {
                        appContext.startActivity(intent)
                    }
                    result.success(true)
                } catch (error: Exception) {
                    result.error("USAGE_ACCESS_SETTINGS_UNAVAILABLE", error.localizedMessage ?: "Unable to open usage access settings.", null)
                }
            }
            "showFloatingAdhkarNow" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(appContext)) {
                    val act = activity
                    if (act == null) {
                        result.error("OVERLAY_ACTIVITY_UNAVAILABLE", "Open Sakeenah before granting overlay permission.", null)
                        return
                    }
                    try {
                        act.startActivity(
                            Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:" + appContext.packageName))
                        )
                        result.success(mapOf("status" to "permission_required", "running" to false))
                    } catch (error: Exception) {
                        result.error("OVERLAY_SETTINGS_UNAVAILABLE", error.localizedMessage ?: "Unable to open overlay permission settings.", null)
                    }
                    return
                }
                try {
                    ContextCompat.startForegroundService(
                        appContext,
                        Intent(appContext, FloatingAdhkarOverlayService::class.java)
                            .setAction(FloatingAdhkarOverlayService.ACTION_SHOW_DHIKR)
                    )
                    result.success(mapOf("status" to "shown", "running" to true))
                } catch (error: Exception) {
                    result.error("OVERLAY_SHOW_FAILED", error.localizedMessage ?: "Unable to show a new dhikr.", null)
                }
            }
            "startFloatingAdhkarOverlay" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(appContext)) {
                    val act = activity
                    if (act == null) {
                        result.error("OVERLAY_ACTIVITY_UNAVAILABLE", "Open Sakeenah before granting overlay permission.", null)
                        return
                    }
                    try {
                        act.startActivity(
                            Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:" + appContext.packageName))
                        )
                        result.success(mapOf("status" to "permission_required", "running" to false))
                    } catch (error: Exception) {
                        result.error("OVERLAY_SETTINGS_UNAVAILABLE", error.localizedMessage ?: "Unable to open overlay permission settings.", null)
                    }
                    return
                }
                try {
                    ContextCompat.startForegroundService(appContext, Intent(appContext, FloatingAdhkarOverlayService::class.java))
                    result.success(mapOf("status" to "started", "running" to true))
                } catch (error: Exception) {
                    result.error("OVERLAY_START_FAILED", error.localizedMessage ?: "Unable to start the floating adhkar service.", null)
                }
            }
            "stopFloatingAdhkarOverlay" -> result.success(appContext.stopService(Intent(appContext, FloatingAdhkarOverlayService::class.java)))
            "getKhushuDndStatus" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                    result.success(mapOf("supported" to false, "permissionGranted" to false, "enabled" to false))
                    return
                }
                val manager = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                val prefs = appContext.getSharedPreferences("khushu_dnd", Context.MODE_PRIVATE)
                val granted = manager.isNotificationPolicyAccessGranted
                result.success(
                    mapOf(
                        "supported" to true,
                        "permissionGranted" to granted,
                        "enabled" to (granted && prefs.getBoolean("enabled", false) &&
                            manager.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_PRIORITY)
                    )
                )
            }
            "openKhushuDndSettings" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                    result.success(false)
                } else {
                    try {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        appContext.startActivity(intent)
                        result.success(true)
                    } catch (error: Exception) {
                        result.error("DND_SETTINGS_UNAVAILABLE", error.localizedMessage ?: "Unable to open Do Not Disturb settings.", null)
                    }
                }
            }
            "setKhushuDndEnabled" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                    result.success(mapOf("status" to "unsupported", "enabled" to false))
                    return
                }
                val enabled = call.argument<Boolean>("enabled") ?: false
                val manager = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                val prefs = appContext.getSharedPreferences("khushu_dnd", Context.MODE_PRIVATE)
                if (enabled) {
                    if (!manager.isNotificationPolicyAccessGranted) {
                        result.success(mapOf("status" to "permission_required", "enabled" to false))
                        return
                    }
                    try {
                        val currentFilter = manager.currentInterruptionFilter
                        if (KhushuDndPolicy.shouldCaptureBaseline(
                                wasEnabled = prefs.getBoolean("enabled", false),
                                currentFilter = currentFilter,
                                managedFilter = NotificationManager.INTERRUPTION_FILTER_PRIORITY
                            )
                        ) {
                            // If the user changed DND outside Sakeenah, treat that as the new baseline.
                            prefs.edit()
                                .putInt("previous_filter", currentFilter)
                                .putBoolean("enabled", true)
                                .apply()
                        }
                        manager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
                        result.success(mapOf("status" to "enabled", "enabled" to true))
                    } catch (error: Exception) {
                        prefs.edit().remove("previous_filter").putBoolean("enabled", false).apply()
                        result.error("DND_ENABLE_FAILED", error.localizedMessage ?: "Unable to enable focus mode.", null)
                    }
                } else {
                    val wasEnabled = prefs.getBoolean("enabled", false)
                    var restored = false
                    try {
                        if (wasEnabled && manager.isNotificationPolicyAccessGranted &&
                            KhushuDndPolicy.shouldRestorePreviousFilter(
                                currentFilter = manager.currentInterruptionFilter,
                                managedFilter = NotificationManager.INTERRUPTION_FILTER_PRIORITY
                            )
                        ) {
                            val previous = prefs.getInt(
                                "previous_filter",
                                NotificationManager.INTERRUPTION_FILTER_ALL
                            )
                            if (previous in setOf(
                                    NotificationManager.INTERRUPTION_FILTER_ALL,
                                    NotificationManager.INTERRUPTION_FILTER_PRIORITY,
                                    NotificationManager.INTERRUPTION_FILTER_NONE,
                                    NotificationManager.INTERRUPTION_FILTER_ALARMS
                                )
                            ) {
                                manager.setInterruptionFilter(previous)
                                restored = true
                            }
                        }
                        prefs.edit().remove("previous_filter").putBoolean("enabled", false).apply()
                        result.success(mapOf("status" to "disabled", "enabled" to false, "restored" to restored))
                    } catch (error: Exception) {
                        result.error("DND_DISABLE_FAILED", error.localizedMessage ?: "Unable to restore the previous notification mode.", null)
                    }
                }
            }
            "getAnasqorPlusOverview" -> {
                pluginScope.launch {
                    try {
                        val plansJson = withContext(Dispatchers.IO) { fetchAnasqorPlusJson("/api/plans", null) }
                        val user = Firebase.auth.currentUser
                        val idToken = user?.getIdToken(false)?.await()?.token
                        var membershipError: String? = null
                        val membershipJson = if (!idToken.isNullOrBlank()) {
                            try {
                                withContext(Dispatchers.IO) {
                                    fetchAnasqorPlusJson("/api/membership/me", idToken)
                                }
                            } catch (error: Exception) {
                                membershipError = error.localizedMessage ?: "Membership verification is unavailable."
                                null
                            }
                        } else {
                            if (user != null) membershipError = "No Firebase ID token was available."
                            null
                        }
                        result.success(
                            mapOf(
                                "plansJson" to plansJson,
                                "membershipJson" to membershipJson,
                                "membershipError" to membershipError,
                                "signedIn" to (user != null),
                                "accountProvider" to if (user != null) "google_or_firebase" else "guest"
                            )
                        )
                    } catch (error: Exception) {
                        result.error("ANASQOR_PLUS_UNAVAILABLE", error.localizedMessage ?: "Membership information is temporarily unavailable.", null)
                    }
                }
            }

            "getLaunchDestination" -> {
                val destination = activity?.intent?.getStringExtra(EXTRA_SHORTCUT_DESTINATION)
                val valid = destination?.takeIf { it in SHORTCUT_DESTINATIONS }
                if (valid != null) activity?.intent?.removeExtra(EXTRA_SHORTCUT_DESTINATION)
                result.success(valid)
            }

            "getHabitLogs" -> {
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        val logs = repository.observeHabitLogs().first()
                        result.success(logs.map(::habitLogToMap))
                    } catch (error: Exception) {
                        result.error("HABIT_LOGS_UNAVAILABLE", error.localizedMessage ?: "Unable to load habit records.", null)
                    }
                }
            }

            "updateHabitLog" -> {
                val field = call.argument<String>("field").orEmpty()
                val booleanFields = setOf(
                    "fajrDone", "dhuhrDone", "asrDone", "maghribDone", "ishaDone",
                    "morningAdhkarDone", "eveningAdhkarDone", "charityOrGoodDeed"
                )
                val pagesDelta = call.argument<Int>("pagesDelta")
                if (field !in booleanFields && field != "quranPagesReadDelta") {
                    result.error("INVALID_HABIT_FIELD", "The requested habit field is not supported.", null)
                    return
                }
                if (field == "quranPagesReadDelta" && pagesDelta == null) {
                    result.error("INVALID_HABIT_DELTA", "A Quran page adjustment is required.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        val repository = GuestLocalRepository(SakeenahDatabase.getInstance(appContext))
                        val dateKey = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
                        val existing = repository.observeHabitLogs().first()
                            .firstOrNull { it.dateKey == dateKey }
                            ?: HabitLog(id = dateKey, userId = "guest_local", dateKey = dateKey)
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val updated = when (field) {
                            "fajrDone" -> existing.copy(fajrDone = enabled)
                            "dhuhrDone" -> existing.copy(dhuhrDone = enabled)
                            "asrDone" -> existing.copy(asrDone = enabled)
                            "maghribDone" -> existing.copy(maghribDone = enabled)
                            "ishaDone" -> existing.copy(ishaDone = enabled)
                            "morningAdhkarDone" -> existing.copy(morningAdhkarDone = enabled)
                            "eveningAdhkarDone" -> existing.copy(eveningAdhkarDone = enabled)
                            "charityOrGoodDeed" -> existing.copy(charityOrGoodDeed = enabled)
                            "quranPagesReadDelta" -> existing.copy(
                                quranPagesRead = (existing.quranPagesRead + pagesDelta!!.toLong()).coerceIn(0L, 604L)
                            )
                            else -> existing
                        }
                        repository.upsertHabitLog(updated)
                        result.success(repository.observeHabitLogs().first().map(::habitLogToMap))
                    } catch (error: Exception) {
                        result.error("HABIT_UPDATE_FAILED", error.localizedMessage ?: "Unable to save this habit.", null)
                    }
                }
            }

            "askIslamicAssistant" -> {
                val prompt = call.argument<String>("prompt")?.trim().orEmpty()
                if (prompt.isEmpty() || prompt.length > 4000) {
                    result.error("INVALID_ASSISTANT_PROMPT", "Enter a question of up to 4,000 characters.", null)
                    return
                }
                if (assistantJob?.isActive == true) {
                    result.error("ASSISTANT_BUSY", "The assistant is already responding.", null)
                    return
                }
                val history = call.argument<List<Map<String, Any?>>>("history").orEmpty()
                    .takeLast(12)
                    .mapNotNull { item ->
                        val role = item["role"]?.toString()
                        val text = item["text"]?.toString()?.trim()?.take(4000)
                        if ((role == "user" || role == "model") && !text.isNullOrBlank()) role to text else null
                    }
                val language = AppLanguage.fromCode(call.argument<String>("languageCode") ?: "ar")
                val useDeepThinking = call.argument<Boolean>("useDeepThinking") ?: false

                assistantJob = pluginScope.launch {
                    try {
                        val database = SakeenahDatabase.getInstance(appContext)
                        val quranRepository = QuranRepository(database)
                        val matchingAyahs = quranRepository.searchAyahs(prompt).take(4)
                        val matchingKnowledge = quranRepository.searchKnowledge(prompt).take(3)
                        val localContext = buildString {
                            matchingAyahs.forEach { ayah ->
                                append("Quran ${ayah.surahNumber}:${ayah.ayahNumber}: ${ayah.uthmaniText} | Tafsir: ${ayah.tafsirAr}\n")
                            }
                            matchingKnowledge.forEach { article ->
                                append("Library [${article.category}] ${article.titleAr}: ${article.summaryAr} (Sources: ${article.sources}; Status: ${article.consensusStatus})\n")
                            }
                        }
                        var finalText = ""
                        IslamicAssistantRepository().streamResponse(
                            userPrompt = prompt,
                            history = history,
                            language = language,
                            useDeepThinking = useDeepThinking,
                            localLibraryContext = localContext
                        ).collect { accumulated ->
                            finalText = accumulated
                            assistantEventSink?.success(mapOf("type" to "partial", "text" to accumulated))
                        }
                        if (finalText.isBlank()) throw IllegalStateException("The assistant returned an empty response.")
                        assistantEventSink?.success(mapOf("type" to "complete", "text" to finalText))
                        result.success(finalText)
                    } catch (error: CancellationException) {
                        assistantEventSink?.success(mapOf("type" to "cancelled"))
                        result.error("ASSISTANT_CANCELLED", "The research response was cancelled.", null)
                    } catch (error: Exception) {
                        assistantEventSink?.success(
                            mapOf("type" to "error", "message" to (error.localizedMessage ?: "Assistant request failed."))
                        )
                        result.error("ASSISTANT_FAILED", error.localizedMessage ?: "The research assistant could not complete the request.", null)
                    } finally {
                        assistantJob = null
                    }
                }
            }

            "cancelIslamicAssistant" -> {
                assistantJob?.cancel()
                result.success(true)
            }

            "getGoogleAccountStatus" -> {
                val user = Firebase.auth.currentUser
                result.success(
                    if (user == null) {
                        mapOf("signedIn" to false)
                    } else {
                        mapOf(
                            "signedIn" to true,
                            "displayName" to (user.displayName ?: ""),
                            "photoUrl" to (user.photoUrl?.toString() ?: "")
                        )
                    }
                )
            }

            "signInWithGoogle" -> {
                val act = activity
                if (act == null) {
                    result.error("GOOGLE_SIGN_IN_NO_ACTIVITY", "Google Sign-In is unavailable right now.", null)
                    return
                }
                val clientId = try {
                    appContext.getString(R.string.default_web_client_id)
                } catch (_: Exception) {
                    result.error("GOOGLE_SIGN_IN_CONFIG_MISSING", "Google Sign-In configuration is missing.", null)
                    return
                }
                if (clientId.isBlank()) {
                    result.error("GOOGLE_SIGN_IN_CONFIG_MISSING", "Google Sign-In configuration is missing.", null)
                    return
                }
                val option = GetSignInWithGoogleOption.Builder(serverClientId = clientId).build()
                val request = GetCredentialRequest.Builder()
                    .addCredentialOption(option)
                    .build()
                pluginScope.launch {
                    try {
                        val credential = CredentialManager.create(act)
                            .getCredential(act, request)
                            .credential
                        if (credential !is CustomCredential ||
                            credential.type != TYPE_GOOGLE_ID_TOKEN_CREDENTIAL
                        ) {
                            result.error("GOOGLE_SIGN_IN_CREDENTIAL_INVALID", "Google returned an unsupported credential.", null)
                            return@launch
                        }
                        val token = GoogleIdTokenCredential.createFrom(credential.data).idToken
                        val authResult = Firebase.auth.signInWithCredential(
                            GoogleAuthProvider.getCredential(token, null)
                        ).await()
                        val user = authResult.user
                        if (user == null) {
                            result.error("GOOGLE_SIGN_IN_EMPTY_USER", "Google Sign-In did not return an account.", null)
                        } else {
                            result.success(
                                mapOf(
                                    "status" to "signed_in",
                                    "displayName" to (user.displayName ?: ""),
                                    "photoUrl" to (user.photoUrl?.toString() ?: "")
                                )
                            )
                        }
                    } catch (_: GetCredentialCancellationException) {
                        result.success(mapOf("status" to "cancelled"))
                    } catch (error: Exception) {
                        result.error(
                            "GOOGLE_SIGN_IN_FAILED",
                            error.localizedMessage ?: "Google Sign-In failed.",
                            null
                        )
                    }
                }
            }

            "signOutGoogle" -> {
                pluginScope.launch {
                    try {
                        runCatching {
                            CredentialManager.create(appContext).clearCredentialState(
                                androidx.credentials.ClearCredentialStateRequest()
                            )
                        }
                        Firebase.auth.signOut()
                        result.success(true)
                    } catch (error: Exception) {
                        result.error(
                            "GOOGLE_SIGN_OUT_FAILED",
                            error.localizedMessage ?: "Unable to sign out.",
                            null
                        )
                    }
                }
            }

            "checkAppUpdate" -> {
                pluginScope.launch {
                    result.success(appUpdateManager.checkForUpdate())
                }
            }

            "downloadAppUpdate" -> {
                pluginScope.launch {
                    result.success(appUpdateManager.downloadAndVerify())
                }
            }

            "installAppUpdate" -> {
                try {
                    result.success(appUpdateManager.installVerifiedApk())
                } catch (error: Exception) {
                    result.error(
                        "APP_UPDATE_INSTALL_FAILED",
                        error.localizedMessage ?: "Unable to open the Android package installer.",
                        null
                    )
                }
            }

            "triggerTasbihHapticPulse" -> {
                val kindName = call.argument<String>("kind")
                    ?: SmartHapticEngine.TasbihPulseKind.SINGLE_TICK.name
                val kind = SmartHapticEngine.TasbihPulseKind.values()
                    .firstOrNull { it.name == kindName }
                if (kind == null) {
                    result.error("INVALID_HAPTIC_KIND", "Choose a supported tasbih pulse kind.", null)
                    return
                }
                SmartHapticEngine.triggerTasbihPulse(appContext, kind)
                result.success(true)
            }

            "refreshTasbihWidget" -> {
                TasbihAppWidgetProvider.updateAll(appContext)
                result.success(true)
            }

            "getPersonalProgressSnapshot" -> {
                pluginScope.launch {
                    try {
                        result.success(LocalPreferencesDataStore(appContext).personalProgressSnapshot())
                    } catch (error: Exception) {
                        result.error(
                            "PERSONAL_PROGRESS_READ_FAILED",
                            error.localizedMessage ?: "Unable to read your saved worship progress.",
                            null
                        )
                    }
                }
            }

            "saveQuranReadingPosition" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 0
                val ayahNumber = call.argument<Int>("ayahNumber") ?: 0
                if (surahNumber !in 1..114 || ayahNumber <= 0) {
                    result.error("INVALID_QURAN_POSITION", "A valid surah and ayah are required.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        LocalPreferencesDataStore(appContext).updateGuestProfileFields(
                            lastReadSurah = surahNumber.toLong(),
                            lastReadAyah = ayahNumber.toLong()
                        )
                        result.success(true)
                    } catch (error: Exception) {
                        result.error(
                            "QURAN_POSITION_SAVE_FAILED",
                            error.localizedMessage ?: "Unable to save the Quran reading position.",
                            null
                        )
                    }
                }
            }

            "saveTasbihTotalCount" -> {
                val total = call.argument<Long>("totalCount") ?: -1L
                if (total < 0L) {
                    result.error("INVALID_TASBIH_TOTAL", "Tasbih count cannot be negative.", null)
                    return
                }
                pluginScope.launch {
                    try {
                        LocalPreferencesDataStore(appContext).updateGuestProfileFields(
                            tasbihTotalCount = total
                        )
                        result.success(total)
                    } catch (error: Exception) {
                        result.error(
                            "TASBIH_SAVE_FAILED",
                            error.localizedMessage ?: "Unable to save the tasbih count.",
                            null
                        )
                    }
                }
            }

            "mergePersonalProgressSnapshot" -> {
                val snapshot = call.argument<Map<*, *>>("snapshot")
                if (snapshot == null) {
                    result.error(
                        "PERSONAL_PROGRESS_BACKUP_INVALID",
                        "The personal progress backup is missing.",
                        null
                    )
                    return
                }
                pluginScope.launch {
                    try {
                        result.success(
                            LocalPreferencesDataStore(appContext).mergePersonalProgressSnapshot(snapshot)
                        )
                    } catch (error: Exception) {
                        result.error(
                            "PERSONAL_PROGRESS_RESTORE_FAILED",
                            error.localizedMessage ?: "Unable to restore saved worship progress.",
                            null
                        )
                    }
                }
            }

            "getQuietHoursSettings" -> {
                pluginScope.launch {
                    try {
                        result.success(LocalPreferencesDataStore(appContext).quietHoursSettingsSnapshot())
                    } catch (error: Exception) {
                        result.error(
                            "QUIET_HOURS_READ_FAILED",
                            error.localizedMessage ?: "Unable to read quiet-hours settings.",
                            null
                        )
                    }
                }
            }

            "saveQuietHoursSettings" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val startMinute = call.argument<Int>("startMinute") ?: -1
                val endMinute = call.argument<Int>("endMinute") ?: -1
                val allowPrayerReminders = call.argument<Boolean>("allowPrayerReminders") ?: true
                if (startMinute !in 0..1439 || endMinute !in 0..1439) {
                    result.error(
                        "INVALID_QUIET_HOURS",
                        "Quiet-hours start and end must be valid minutes of the day.",
                        null
                    )
                    return
                }
                pluginScope.launch {
                    try {
                        val preferences = LocalPreferencesDataStore(appContext)
                        preferences.updateQuietHours(
                            enabled = enabled,
                            startMinute = startMinute,
                            endMinute = endMinute,
                            allowPrayerReminders = allowPrayerReminders
                        )
                        result.success(preferences.quietHoursSettingsSnapshot())
                    } catch (error: Exception) {
                        result.error(
                            "QUIET_HOURS_SAVE_FAILED",
                            error.localizedMessage ?: "Unable to save quiet-hours settings.",
                            null
                        )
                    }
                }
            }

            "getPrayerPreferences" -> {
                pluginScope.launch {
                    try {
                        result.success(LocalPreferencesDataStore(appContext).prayerSettingsSnapshot())
                    } catch (error: Exception) {
                        result.error(
                            "PRAYER_SETTINGS_READ_FAILED",
                            error.localizedMessage ?: "Unable to read saved prayer settings.",
                            null
                        )
                    }
                }
            }

            "savePrayerPreferences" -> {
                val cityName = call.argument<String>("cityName")?.trim()?.take(80)
                val latitude = call.argument<Double>("latitude")
                val longitude = call.argument<Double>("longitude")
                val methodId = call.argument<String>("methodId")?.trim()
                val timeZoneId = call.argument<String>("timeZoneId")
                val usesDeviceTimeZone = call.argument<Boolean>("usesDeviceTimeZone") ?: false
                val notificationsEnabled = call.argument<Boolean>("notificationsEnabled")

                if (cityName.isNullOrBlank() || latitude == null || longitude == null || methodId.isNullOrBlank()) {
                    result.error(
                        "INVALID_PRAYER_SETTINGS",
                        "A city name, coordinates and calculation method are required.",
                        null
                    )
                    return
                }
                if (latitude !in -90.0..90.0 || longitude !in -180.0..180.0) {
                    result.error("INVALID_COORDINATES", "Coordinates are outside valid ranges", null)
                    return
                }

                val prayerTimeZone = resolvePrayerTimeZone(timeZoneId, usesDeviceTimeZone)
                pluginScope.launch {
                    try {
                        val preferences = LocalPreferencesDataStore(appContext)
                        preferences.updateGuestProfileFields(
                            cityName = cityName,
                            latitude = latitude,
                            longitude = longitude,
                            calculationMethod = methodId,
                            timeZoneId = prayerTimeZone.id,
                            usesDeviceTimeZone = usesDeviceTimeZone,
                            notificationsEnabled = notificationsEnabled
                        )
                        if (notificationsEnabled == false) {
                            val schedule = PrayerCalculator.calculateToday(
                                latitude = latitude,
                                longitude = longitude,
                                method = CalculationMethod.fromId(methodId),
                                calendar = Calendar.getInstance(prayerTimeZone)
                            )
                            PrayerReminderScheduler.scheduleDailyReminders(
                                context = appContext,
                                schedule = schedule,
                                language = AppLanguage.fromCode(
                                    preferences.prefsFlow.first().localLanguageFallback
                                ),
                                enabled = false,
                                timeZone = prayerTimeZone
                            )
                        }
                        result.success(true)
                    } catch (error: Exception) {
                        result.error(
                            "PRAYER_SETTINGS_SAVE_FAILED",
                            error.localizedMessage ?: "Unable to save prayer settings.",
                            null
                        )
                    }
                }
            }

            "getHijriSnapshot" -> {
                try {
                    val snapshot = HijriLunarEngine.computeSnapshot()
                    result.success(
                        mapOf(
                            "hijriDay" to snapshot.hijriDay,
                            "hijriMonthIndex" to snapshot.hijriMonthIndex,
                            "hijriMonthNameArabic" to snapshot.hijriMonthNameArabic,
                            "hijriYear" to snapshot.hijriYear,
                            "formattedHijriArabic" to snapshot.formattedHijriArabic,
                            "phaseFraction" to snapshot.phaseFraction.toDouble(),
                            "illuminationPercent" to snapshot.illuminationPercent,
                            "phaseKind" to snapshot.phaseKind.name,
                            "phaseLabelArabic" to snapshot.phaseKind.labelArabic,
                            "phaseReflectionArabic" to snapshot.phaseKind.reflectionArabic,
                            "isWhiteDayToday" to snapshot.isWhiteDayToday,
                            "isMondayOrThursday" to snapshot.isMondayOrThursday,
                            "upcomingHighlights" to snapshot.upcomingVirtuousHighlights,
                            "monthGrid" to snapshot.monthGrid.map { day ->
                                mapOf(
                                    "hijriDay" to day.hijriDay,
                                    "dayOfWeekCalendar" to day.dayOfWeekCalendar,
                                    "isToday" to day.isToday,
                                    "isWhiteDay" to day.isWhiteDay,
                                    "isSunnahFastingDay" to day.isSunnahFastingDay,
                                    "specialOccasionArabic" to day.specialOccasionArabic
                                )
                            }
                        )
                    )
                } catch (_: Exception) {
                    result.error("HIJRI_CALENDAR_UNAVAILABLE", "Unable to calculate the Hijri calendar.", null)
                }
            }

            "getCurrentLocation" -> {
                if (!hasLocationPermission()) {
                    result.error(
                        "LOCATION_PERMISSION_REQUIRED",
                        "Approximate location permission is required to calculate local prayer times.",
                        null
                    )
                    return
                }
                pluginScope.launch {
                    try {
                        val location = readApproximateLocation()
                        if (location == null) {
                            result.error(
                                "LOCATION_UNAVAILABLE",
                                "Could not obtain a recent device location. Turn on location services and try again.",
                                null
                            )
                        } else {
                            result.success(
                                mapOf(
                                    "latitude" to location.latitude,
                                    "longitude" to location.longitude,
                                    "timeZoneId" to TimeZone.getDefault().id
                                )
                            )
                        }
                    } catch (error: SecurityException) {
                        result.error(
                            "LOCATION_PERMISSION_REQUIRED",
                            "Approximate location permission is required.",
                            null
                        )
                    } catch (error: Exception) {
                        result.error(
                            "LOCATION_UNAVAILABLE",
                            error.localizedMessage ?: "Unable to determine the device location.",
                            null
                        )
                    }
                }
            }

            "calculatePrayerTimes" -> {
                val latitude = call.argument<Double>("latitude")
                val longitude = call.argument<Double>("longitude")
                val methodId = call.argument<String>("methodId")
                if (latitude == null || longitude == null || methodId.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENTS", "latitude, longitude and methodId are required", null)
                    return
                }
                if (latitude !in -90.0..90.0 || longitude !in -180.0..180.0) {
                    result.error("INVALID_COORDINATES", "Coordinates are outside valid ranges", null)
                    return
                }
                try {
                    val timeZoneId = call.argument<String>("timeZoneId")
                    val usesDeviceTimeZone = call.argument<Boolean>("usesDeviceTimeZone") ?: false
                    val timeZone = resolvePrayerTimeZone(timeZoneId, usesDeviceTimeZone)
                    val calculationCalendar = Calendar.getInstance(timeZone)
                    val schedule = PrayerCalculator.calculateToday(
                        latitude = latitude,
                        longitude = longitude,
                        method = CalculationMethod.fromId(methodId),
                        calendar = calculationCalendar
                    )
                    val minutes = mapOf(
                        "FAJR" to schedule.fajrMinutes,
                        "SUNRISE" to schedule.sunriseMinutes,
                        "DHUHR" to schedule.dhuhrMinutes,
                        "ASR" to schedule.asrMinutes,
                        "MAGHRIB" to schedule.maghribMinutes,
                        "ISHA" to schedule.ishaMinutes
                    )
                    result.success(
                        mapOf(
                            "prayers" to minutes.mapValues { (_, value) ->
                                mapOf(
                                    "minutes" to value,
                                    "time" to PrayerCalculator.formatMinutes(value)
                                )
                            },
                            "currentLocalMinutes" to (
                                calculationCalendar.get(Calendar.HOUR_OF_DAY) * 60 +
                                    calculationCalendar.get(Calendar.MINUTE)
                                ),
                            "utcOffsetMinutes" to (
                                timeZone.getOffset(calculationCalendar.timeInMillis) / 60_000
                                )
                        )
                    )
                } catch (error: Exception) {
                    result.error(
                        "PRAYER_CALCULATION_FAILED",
                        error.localizedMessage ?: "The native prayer calculator failed.",
                        mapOf("cause" to error.javaClass.simpleName)
                    )
                }
            }

            "schedulePrayerReminders" -> {
                val lat = call.argument<Double>("latitude")
                val lng = call.argument<Double>("longitude")
                val methodId = call.argument<String>("methodId")
                val langCode = call.argument<String>("languageCode") ?: "ar"
                val cityName = call.argument<String>("cityName")?.take(80) ?: "Saved location"
                val timeZoneId = call.argument<String>("timeZoneId")
                val usesDeviceTimeZone = call.argument<Boolean>("usesDeviceTimeZone") ?: false
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (lat == null || lng == null || methodId.isNullOrBlank()) {
                    result.error("INVALID_ARGUMENTS", "latitude, longitude and methodId are required", null)
                    return
                }
                if (lat !in -90.0..90.0 || lng !in -180.0..180.0) {
                    result.error("INVALID_COORDINATES", "Coordinates are outside valid ranges", null)
                    return
                }
                val prayerTimeZone = try {
                    resolvePrayerTimeZone(timeZoneId, usesDeviceTimeZone)
                } catch (error: IllegalArgumentException) {
                    result.error("INVALID_TIME_ZONE", error.message, null)
                    return
                }

                if (enabled && !hasNotificationPermission()) {
                    result.success(false)
                    return
                }
                pluginScope.launch {
                    try {
                        val localPrefs = LocalPreferencesDataStore(appContext)
                        localPrefs.updateGuestProfileFields(
                            cityName = cityName,
                            latitude = lat,
                            longitude = lng,
                            calculationMethod = methodId,
                            timeZoneId = prayerTimeZone.id,
                            usesDeviceTimeZone = usesDeviceTimeZone,
                            notificationsEnabled = enabled
                        )
                        localPrefs.setLocalLanguage(langCode)
                        val schedule = PrayerCalculator.calculateToday(
                            latitude = lat,
                            longitude = lng,
                            method = CalculationMethod.fromId(methodId),
                            calendar = Calendar.getInstance(prayerTimeZone)
                        )
                        PrayerReminderScheduler.scheduleDailyReminders(
                            context = appContext,
                            schedule = schedule,
                            language = AppLanguage.fromCode(langCode),
                            enabled = enabled,
                            timeZone = prayerTimeZone
                        )
                        result.success(true)
                    } catch (error: Exception) {
                        result.error(
                            "PRAYER_REMINDER_SYNC_FAILED",
                            error.localizedMessage ?: "Unable to save prayer reminder settings.",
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

            "getAmbientSoundState" -> {
                val state = ambientSoundEngine.state.value
                result.success(
                    mapOf(
                        "isMuted" to state.isMuted,
                        "isPlaying" to state.isPlaying,
                        "soundscape" to state.soundscape.name
                    )
                )
            }

            "toggleAmbientSound" -> {
                ambientSoundEngine.toggleMute()
                result.success(null)
            }

            "setAmbientSoundscape" -> {
                val selected = call.argument<String>("soundscape")
                    ?.let { id -> AmbientSoundscape.entries.firstOrNull { it.name == id } }
                if (selected == null) {
                    result.error("INVALID_SOUNDSCAPE", "Choose a supported ambient soundscape.", null)
                    return
                }
                ambientSoundEngine.setSoundscape(selected)
                result.success(null)
            }

            "playSoftDhikrPulse" -> {
                ambientSoundEngine.playSoftDhikrPulse()
                result.success(null)
            }

            "playQuranAudio" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 1
                val ayahNumber = call.argument<Int>("ayahNumber") ?: 1
                val audioUrl = call.argument<String>("audioUrl").orEmpty()
                val reciterId = call.argument<String>("reciterId") ?: ReciterOption.ALAFASY.id
                val reciter = ReciterOption.values().firstOrNull { it.id == reciterId }
                if (reciter == null) {
                    result.error("INVALID_AUDIO_REQUEST", "A supported reciter is required.", null)
                    return
                }
                val expectedAudioUrl = QuranAudioRequestPolicy.expectedUrl(
                    reciter = reciter,
                    surahNumber = surahNumber,
                    ayahNumber = ayahNumber
                )
                if (expectedAudioUrl == null || audioUrl != expectedAudioUrl) {
                    result.error(
                        "INVALID_AUDIO_REQUEST",
                        "The recitation URL does not match the selected Quran ayah and reciter.",
                        null
                    )
                    return
                }
                val repeatTarget = call.argument<Int>("repeatTarget") ?: 1
                audioPlayer.setReciter(reciter)
                audioPlayer.setRepeatTarget(repeatTarget)
                val playableSource = audioDownloadManager
                    .findCachedAyahFile(reciter, surahNumber, ayahNumber)
                    ?.absolutePath ?: audioUrl
                audioPlayer.playAyah(surahNumber, ayahNumber, playableSource)
                result.success(null)
            }

            "playQuranSurahAudio" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 0
                val ayahs = call.argument<List<Map<String, Any?>>>("ayahs").orEmpty()
                val reciterId = call.argument<String>("reciterId") ?: ReciterOption.ALAFASY.id
                val reciter = ReciterOption.values().firstOrNull { it.id == reciterId }
                val surah = SakeenahSeedSurahs.all114Surahs.getOrNull(surahNumber - 1)
                if (reciter == null || surah == null || surah.number != surahNumber ||
                    ayahs.size != surah.ayahCount) {
                    result.error("INVALID_SURAH_AUDIO_REQUEST", "A complete ayah list for a valid surah and reciter is required.", null)
                    return
                }
                val firstGlobalAyah = SakeenahSeedSurahs.all114Surahs
                    .take(surahNumber - 1)
                    .sumOf { it.ayahCount } + 1
                val queue = ayahs.mapIndexedNotNull { index, row ->
                    val expectedAyahNumber = index + 1
                    val ayahNumber = (row["ayahNumber"] as? Number)?.toInt()
                    val globalNumber = (row["globalNumber"] as? Number)?.toInt()
                    if (ayahNumber == null || globalNumber == null ||
                        ayahNumber != expectedAyahNumber ||
                        globalNumber != firstGlobalAyah + index) return@mapIndexedNotNull null
                    val expectedUrl = QuranAudioRequestPolicy.expectedUrl(reciter, surahNumber, ayahNumber)
                        ?: return@mapIndexedNotNull null
                    val source = audioDownloadManager.findCachedAyahFile(reciter, surahNumber, ayahNumber)
                        ?.absolutePath ?: expectedUrl
                    ayahNumber to source
                }
                if (queue.size != surah.ayahCount) {
                    result.error("INVALID_SURAH_AUDIO_QUEUE", "The surah audio queue is incomplete or out of order.", null)
                    return
                }
                val repeatTarget = (call.argument<Int>("repeatTarget") ?: 1).coerceIn(1, 20)
                audioPlayer.setReciter(reciter)
                audioPlayer.setRepeatTarget(repeatTarget)
                audioPlayer.playQueueFrom(surahNumber, queue, 0)
                result.success(null)
            }

            "getQuranAudioDownloadStatus" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 0
                val reciterId = call.argument<String>("reciterId") ?: ReciterOption.ALAFASY.id
                val reciter = ReciterOption.values().firstOrNull { it.id == reciterId }
                if (reciter == null || surahNumber !in 1..114) {
                    result.error("INVALID_DOWNLOAD_REQUEST", "A supported reciter and surah are required.", null)
                    return
                }
                try {
                    result.success(downloadProgressMap(audioDownloadManager.getProgress(reciter, surahNumber), "idle"))
                } catch (error: Exception) {
                    result.error("DOWNLOAD_STATUS_FAILED", error.localizedMessage ?: "Unable to read audio download status.", null)
                }
            }

            "downloadQuranSurah" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 0
                val reciterId = call.argument<String>("reciterId") ?: ReciterOption.ALAFASY.id
                val reciter = ReciterOption.values().firstOrNull { it.id == reciterId }
                if (reciter == null || surahNumber !in 1..114) {
                    result.error("INVALID_DOWNLOAD_REQUEST", "A supported reciter and surah are required.", null)
                    return
                }
                if (audioDownloadJob?.isActive == true) {
                    result.error("DOWNLOAD_BUSY", "Another Quran audio download is already running.", null)
                    return
                }
                audioDownloadJob = pluginScope.launch {
                    try {
                        val progress = audioDownloadManager.downloadSurah(reciter, surahNumber) { update ->
                            val payload = downloadProgressMap(update, "downloading")
                            pluginScope.launch { audioDownloadSink?.success(payload) }
                        }
                        audioDownloadSink?.success(downloadProgressMap(progress, "complete"))
                    } catch (_: CancellationException) {
                        audioDownloadSink?.success(
                            mapOf(
                                "status" to "cancelled",
                                "reciterId" to reciter.id,
                                "surahNumber" to surahNumber
                            )
                        )
                    } catch (error: Exception) {
                        audioDownloadSink?.success(
                            mapOf(
                                "status" to "error",
                                "reciterId" to reciter.id,
                                "surahNumber" to surahNumber,
                                "errorMessage" to (error.localizedMessage ?: "Audio download failed.")
                            )
                        )
                    }
                }
                result.success(true)
            }

            "cancelQuranSurahDownload" -> {
                audioDownloadJob?.cancel()
                audioDownloadJob = null
                result.success(true)
            }

            "deleteQuranSurahAudio" -> {
                val surahNumber = call.argument<Int>("surahNumber") ?: 0
                val reciterId = call.argument<String>("reciterId") ?: ReciterOption.ALAFASY.id
                val reciter = ReciterOption.values().firstOrNull { it.id == reciterId }
                if (reciter == null || surahNumber !in 1..114) {
                    result.error("INVALID_DOWNLOAD_REQUEST", "A supported reciter and surah are required.", null)
                    return
                }
                try {
                    audioDownloadManager.deleteSurah(reciter, surahNumber)
                    result.success(true)
                } catch (error: Exception) {
                    result.error("DOWNLOAD_DELETE_FAILED", error.localizedMessage ?: "Unable to delete downloaded audio.", null)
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

            "getQuranRecitationTimer" -> {
                val state = audioPlayer.state.value
                result.success(
                    mapOf(
                        "mode" to state.recitationTimerMode,
                        "durationMinutes" to state.recitationTimerDurationMinutes,
                        "deadlineElapsedRealtimeMs" to state.recitationTimerDeadlineElapsedMs,
                        "surahNumber" to state.recitationTimerSurahNumber,
                        "finalAyahNumber" to state.recitationTimerFinalAyahNumber
                    )
                )
            }

            "setQuranRecitationTimer" -> {
                val mode = call.argument<String>("mode")?.trim()?.uppercase()
                try {
                    val state = when (mode) {
                        "DURATION" -> {
                            val minutes = call.argument<Int>("durationMinutes") ?: 0
                            audioPlayer.setStopAfterDuration(minutes)
                            audioPlayer.state.value
                        }
                        "SURAH_END" -> {
                            if (audioPlayer.setStopAtSurahEnd() == null) {
                                result.error(
                                    "RECITATION_NOT_ACTIVE",
                                    "Start Quran recitation before choosing the end-of-surah timer.",
                                    null
                                )
                                return
                            }
                            audioPlayer.state.value
                        }
                        else -> {
                            result.error(
                                "INVALID_RECITATION_TIMER",
                                "Choose a duration or the end of the current surah.",
                                null
                            )
                            return
                        }
                    }
                    result.success(
                        mapOf(
                            "mode" to state.recitationTimerMode,
                            "durationMinutes" to state.recitationTimerDurationMinutes,
                            "deadlineElapsedRealtimeMs" to state.recitationTimerDeadlineElapsedMs,
                            "surahNumber" to state.recitationTimerSurahNumber,
                            "finalAyahNumber" to state.recitationTimerFinalAyahNumber
                        )
                    )
                } catch (error: IllegalArgumentException) {
                    result.error(
                        "INVALID_RECITATION_TIMER",
                        error.localizedMessage ?: "The recitation timer duration is invalid.",
                        null
                    )
                } catch (error: Exception) {
                    result.error(
                        "RECITATION_TIMER_FAILED",
                        error.localizedMessage ?: "Unable to set the recitation timer.",
                        null
                    )
                }
            }

            "cancelQuranRecitationTimer" -> {
                audioPlayer.cancelRecitationTimer()
                result.success(true)
            }

            "openTanzilSource" -> {
                val intent = Intent(Intent.ACTION_VIEW, Uri.parse(TANZIL_SOURCE_URL))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                try {
                    appContext.startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("SOURCE_LINK_UNAVAILABLE", "Unable to open the official Tanzil source page", null)
                }
            }

            "exportBackup" -> {
                val json = call.argument<String>("json")
                if (json.isNullOrBlank() || json.toByteArray(Charsets.UTF_8).size > MAX_BACKUP_BYTES) {
                    result.error("INVALID_BACKUP_SIZE", "The backup file is empty or larger than the allowed size.", null)
                    return
                }
                launchBackupDocumentPicker("export", json, result)
            }

            "importBackup" -> {
                launchBackupDocumentPicker("import", null, result)
            }

            "shareContent" -> {
                val title = call.argument<String>("title") ?: "Sakeenah"
                val content = call.argument<String>("content").orEmpty()
                val fileName = call.argument<String>("fileName")
                shareTextOrLocalFile(title, content, fileName)
                result.success(null)
            }

            "shareImageBytes" -> {
                val act = activity
                if (act == null) {
                    result.error("SHARE_ACTIVITY_UNAVAILABLE", "The share service is not available right now.", null)
                    return
                }
                val imageBytes = call.argument<ByteArray>("pngBytes")
                val validPng = imageBytes != null &&
                    imageBytes.size in PNG_SIGNATURE.size..MAX_SHARE_IMAGE_BYTES &&
                    imageBytes.copyOfRange(0, PNG_SIGNATURE.size).contentEquals(PNG_SIGNATURE)
                if (!validPng) {
                    result.error("INVALID_SHARE_IMAGE", "The image is not a valid PNG or exceeds the allowed size.", null)
                    return
                }
                try {
                    val title = (call.argument<String>("title") ?: "Sakeenah").take(80)
                    val shareDir = File(appContext.cacheDir, "shared_cards").apply { mkdirs() }
                    val imageFile = File(shareDir, "sakeenah-card-${System.currentTimeMillis()}.png")
                    imageFile.outputStream().use { it.write(imageBytes!!) }
                    val uri = FileProvider.getUriForFile(
                        appContext,
                        "${appContext.packageName}.fileprovider",
                        imageFile
                    )
                    val shareIntent = Intent(Intent.ACTION_SEND).apply {
                        type = "image/png"
                        putExtra(Intent.EXTRA_STREAM, uri)
                        putExtra(Intent.EXTRA_SUBJECT, title)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    act.startActivity(Intent.createChooser(shareIntent, title))
                    result.success(true)
                } catch (error: Exception) {
                    result.error(
                        "SHARE_IMAGE_FAILED",
                        error.localizedMessage ?: "Unable to share the designed card.",
                        null
                    )
                }
            }

            else -> result.notImplemented()
        }
    }

    private suspend fun hifzProgressToMaps(repository: GuestLocalRepository): List<Map<String, Any>> =
        repository.observeAllHifzProgress().first().values.map { item ->
            mapOf(
                "ayahId" to item.ayahId,
                "surahNumber" to item.surahNumber,
                "ayahNumber" to item.ayahNumber,
                "masteryLevel" to item.masteryLevel,
                "nextReviewAtMs" to item.nextReviewAtMs,
                "reviewCount" to item.reviewCount
            )
        }

    private suspend fun customDhikrsToMaps(repository: GuestLocalRepository): List<Map<String, Any>> =
        repository.observeCustomDhikrs().first().map { item ->
            mapOf(
                "id" to item.id,
                "arabicText" to item.arabicText,
                "sourceNote" to item.sourceNote,
                "targetCount" to item.targetCount,
                "currentCount" to item.currentCount
            )
        }

    private suspend fun dhikrBookmarksToMaps(repository: GuestLocalRepository): List<Map<String, Any>> =
        repository.observeBookmarks().first()
            .filter { it.itemType == "DHIKR" }
            .map { item ->
                mapOf(
                    "id" to item.id,
                    "title" to item.title,
                    "subtitle" to item.subtitle,
                    "referenceId" to item.referenceId
                )
            }

    private fun fetchAnasqorPlusJson(path: String, idToken: String?): String {
        require(path == "/api/plans" || path == "/api/membership/me") { "Unsupported ANASQOR Plus endpoint." }
        val connection = URL(ANASQOR_PLUS_BASE_URL + path).openConnection() as HttpURLConnection
        try {
            connection.requestMethod = "GET"
            connection.connectTimeout = 8_000
            connection.readTimeout = 8_000
            connection.setRequestProperty("Accept", "application/json")
            if (!idToken.isNullOrBlank()) connection.setRequestProperty("Authorization", "Bearer " + idToken)
            val status = connection.responseCode
            val stream = if (status in 200..299) connection.inputStream else connection.errorStream
            val body = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()
            if (body.length > 512 * 1024) throw IOException("Membership response exceeded the allowed size.")
            if (status !in 200..299) {
                val message = runCatching { JSONObject(body).optString("message", "HTTP " + status) }.getOrDefault("HTTP " + status)
                throw IOException(message)
            }
            JSONObject(body)
            return body
        } finally {
            connection.disconnect()
        }
    }

    private fun configureHomeScreenShortcuts() {
        data class ShortcutDestination(
            val route: String,
            val shortLabel: String,
            val longLabel: String,
            val iconRes: Int,
            val rank: Int
        )

        // Preserve the four dedicated Noor shortcuts, plus prayer times.
        val destinations = listOf(
            ShortcutDestination(
                route = "quran_resume",
                shortLabel = "متابعة التلاوة",
                longLabel = "متابعة آخر آية في المصحف الشريف",
                iconRes = R.drawable.ic_shortcut_quran,
                rank = 0
            ),
            ShortcutDestination(
                route = "dhikr",
                shortLabel = "مسبحة سكينة",
                longLabel = "فتح المسبحة للتسبيح",
                iconRes = R.drawable.ic_shortcut_tasbih,
                rank = 1
            ),
            ShortcutDestination(
                route = "adhkar_morning",
                shortLabel = "أذكار الصباح",
                longLabel = "قراءة أذكار الصباح المأثورة",
                iconRes = R.drawable.ic_shortcut_morning,
                rank = 2
            ),
            ShortcutDestination(
                route = "adhkar_evening",
                shortLabel = "أذكار المساء",
                longLabel = "قراءة أذكار المساء المأثورة",
                iconRes = R.drawable.ic_shortcut_evening,
                rank = 3
            ),
            ShortcutDestination(
                route = "prayer",
                shortLabel = "مواقيت الصلاة",
                longLabel = "مواقيت الصلاة واتجاه القبلة",
                iconRes = R.drawable.ic_shortcut_prayer,
                rank = 4
            )
        )

        val shortcuts = destinations.map { destination ->
            ShortcutInfoCompat.Builder(appContext, "sakeenah_${destination.route}")
                .setShortLabel(destination.shortLabel)
                .setLongLabel(destination.longLabel)
                .setIcon(IconCompat.createWithResource(appContext, destination.iconRes))
                .setRank(destination.rank)
                .setIntent(
                    Intent(appContext, com.example.FlutterHostActivity::class.java).apply {
                        action = Intent.ACTION_VIEW
                        putExtra(EXTRA_SHORTCUT_DESTINATION, destination.route)
                        addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                    }
                )
                .build()
        }
        ShortcutManagerCompat.setDynamicShortcuts(appContext, shortcuts)
    }

    override fun onNewIntent(intent: Intent): Boolean {
        val destination = intent.getStringExtra(EXTRA_SHORTCUT_DESTINATION)
            ?.takeIf { it in SHORTCUT_DESTINATIONS }
            ?: return false
        activity?.setIntent(intent)
        shortcutEventSink?.success(destination)
        return true
    }

    private fun habitLogToMap(log: HabitLog): Map<String, Any> = mapOf(
        "dateKey" to log.dateKey,
        "fajrDone" to log.fajrDone,
        "dhuhrDone" to log.dhuhrDone,
        "asrDone" to log.asrDone,
        "maghribDone" to log.maghribDone,
        "ishaDone" to log.ishaDone,
        "morningAdhkarDone" to log.morningAdhkarDone,
        "eveningAdhkarDone" to log.eveningAdhkarDone,
        "quranPagesRead" to log.quranPagesRead,
        "tasbihCount" to log.tasbihCount,
        "charityOrGoodDeed" to log.charityOrGoodDeed
    )

    private fun launchBackupDocumentPicker(
        operation: String,
        json: String?,
        result: MethodChannel.Result
    ) {
        val act = activity
        if (act == null) {
            result.error("BACKUP_ACTIVITY_UNAVAILABLE", "The document picker is not available right now.", null)
            return
        }
        if (pendingDocumentResult != null) {
            result.error("BACKUP_PICKER_BUSY", "Another backup file operation is already open.", null)
            return
        }

        val intent = when (operation) {
            "export" -> Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "application/json"
                putExtra(Intent.EXTRA_TITLE, "sakeenah-backup.json")
            }
            "import" -> Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
                putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/json", "text/plain"))
            }
            else -> {
                result.error("BACKUP_OPERATION_UNKNOWN", "Unknown backup document operation.", null)
                return
            }
        }

        pendingDocumentResult = result
        pendingDocumentOperation = operation
        pendingBackupExportJson = json
        try {
            act.startActivityForResult(intent, REQ_BACKUP_DOCUMENT)
        } catch (error: Exception) {
            pendingDocumentResult = null
            pendingDocumentOperation = null
            pendingBackupExportJson = null
            result.error(
                "BACKUP_PICKER_UNAVAILABLE",
                error.localizedMessage ?: "Unable to open the document picker.",
                null
            )
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?
    ): Boolean {
        if (requestCode != REQ_BACKUP_DOCUMENT) return false

        val result = pendingDocumentResult
        val operation = pendingDocumentOperation
        val json = pendingBackupExportJson
        pendingDocumentResult = null
        pendingDocumentOperation = null
        pendingBackupExportJson = null

        if (result == null || operation == null) return true
        if (resultCode != Activity.RESULT_OK) {
            if (operation == "export") result.success(false) else result.success(null)
            return true
        }

        val uri = data?.data
        if (uri == null) {
            result.error("BACKUP_URI_MISSING", "The selected backup file could not be opened.", null)
            return true
        }

        pluginScope.launch {
            try {
                when (operation) {
                    "export" -> {
                        val content = json ?: throw IOException("Backup content is missing.")
                        withContext(Dispatchers.IO) {
                            val output = appContext.contentResolver.openOutputStream(uri, "w")
                                ?: throw IOException("Unable to open the destination file.")
                            output.use { stream ->
                                stream.write(content.toByteArray(Charsets.UTF_8))
                                stream.flush()
                            }
                        }
                        result.success(true)
                    }
                    "import" -> {
                        val raw = withContext(Dispatchers.IO) {
                            val input = appContext.contentResolver.openInputStream(uri)
                                ?: throw IOException("Unable to open the selected backup file.")
                            input.use { stream ->
                                val output = ByteArrayOutputStream()
                                val buffer = ByteArray(8 * 1024)
                                var total = 0
                                while (true) {
                                    val count = stream.read(buffer)
                                    if (count < 0) break
                                    total += count
                                    if (total > MAX_BACKUP_BYTES) {
                                        throw IOException("The selected backup exceeds the 5 MB size limit.")
                                    }
                                    output.write(buffer, 0, count)
                                }
                                String(output.toByteArray(), Charsets.UTF_8)
                            }
                        }
                        result.success(raw)
                    }
                }
            } catch (error: Exception) {
                result.error(
                    "BACKUP_FILE_OPERATION_FAILED",
                    error.localizedMessage ?: "Unable to complete the backup file operation.",
                    null
                )
            }
        }
        return true
    }

    private fun downloadProgressMap(
        progress: QuranAudioDownloadProgress,
        status: String
    ): Map<String, Any> = mapOf(
        "status" to status,
        "reciterId" to progress.reciterId,
        "surahNumber" to progress.surahNumber,
        "downloadedAyahs" to progress.downloadedAyahs,
        "totalAyahs" to progress.totalAyahs,
        "downloadedBytes" to progress.downloadedBytes,
        "isComplete" to progress.isComplete
    )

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

    private fun resolvePrayerTimeZone(
        requestedTimeZoneId: String?,
        usesDeviceTimeZone: Boolean
    ): TimeZone {
        if (usesDeviceTimeZone) return TimeZone.getDefault()

        val zoneId = requestedTimeZoneId?.trim().orEmpty()
        if (zoneId.isEmpty()) return TimeZone.getDefault()

        // Android's available-ID list can differ between OS/ICU versions.
        // Accept known IANA IDs and explicit GMT/UTC offsets. If a stale or
        // unsupported saved ID is encountered, use the device zone instead
        // of failing the entire prayer schedule.
        if (zoneId in TimeZone.getAvailableIDs() || zoneId == "UTC" || zoneId == "GMT") {
            return TimeZone.getTimeZone(zoneId)
        }
        if (zoneId.startsWith("GMT+") || zoneId.startsWith("GMT-")) {
            val parsedOffset = TimeZone.getTimeZone(zoneId)
            if (parsedOffset.id == zoneId) return parsedOffset
        }
        return TimeZone.getDefault()
    }

    private fun hasNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            appContext,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun hasLocationPermission(): Boolean {
        return ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_COARSE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED ||
            ContextCompat.checkSelfPermission(appContext, Manifest.permission.ACCESS_FINE_LOCATION) ==
            PackageManager.PERMISSION_GRANTED
    }

    @SuppressLint("MissingPermission")
    private suspend fun readApproximateLocation(): Location? {
        // 1) Google Play services (absent on Huawei / de-Googled devices, so guarded).
        try {
            val client = LocationServices.getFusedLocationProviderClient(appContext)
            val current = withTimeoutOrNull(12_000L) {
                client.getCurrentLocation(
                    Priority.PRIORITY_BALANCED_POWER_ACCURACY,
                    CancellationTokenSource().token
                ).await()
            }
            if (current != null) return current
            val cached = withTimeoutOrNull(4_000L) { client.lastLocation.await() }
            if (cached != null && System.currentTimeMillis() - cached.time in 0L..(6L * 60L * 60L * 1000L)) {
                return cached
            }
        } catch (error: SecurityException) {
            throw error
        } catch (_: Throwable) {
            // Fall through to the platform LocationManager.
        }
        // 2) Platform LocationManager: works without Google services.
        return readPlatformLocation()
    }

    @SuppressLint("MissingPermission")
    private suspend fun readPlatformLocation(): Location? {
        val manager = appContext.getSystemService(Context.LOCATION_SERVICE) as? LocationManager ?: return null
        val providers = try { manager.getProviders(true) } catch (_: Exception) { emptyList<String>() }
        // City-level accuracy is enough for prayer times, so accept an old fix.
        val lastKnown = providers.mapNotNull { name ->
            try { manager.getLastKnownLocation(name) } catch (_: Exception) { null }
        }.maxByOrNull { it.time }
        if (lastKnown != null && System.currentTimeMillis() - lastKnown.time <= 7L * 24L * 60L * 60L * 1000L) {
            return lastKnown
        }
        val provider = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER)
            .firstOrNull { it in providers } ?: return lastKnown
        val fresh = withTimeoutOrNull(20_000L) {
            kotlinx.coroutines.suspendCancellableCoroutine<Location?> { cont ->
                val signal = android.os.CancellationSignal()
                cont.invokeOnCancellation { signal.cancel() }
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                        manager.getCurrentLocation(provider, signal, ContextCompat.getMainExecutor(appContext)) { loc ->
                            if (cont.isActive) cont.resume(loc) {}
                        }
                    } else {
                        @Suppress("DEPRECATION")
                        manager.requestSingleUpdate(provider, object : android.location.LocationListener {
                            override fun onLocationChanged(location: Location) { if (cont.isActive) cont.resume(location) {} }
                            @Deprecated("Deprecated in Java")
                            override fun onStatusChanged(p: String?, status: Int, extras: android.os.Bundle?) {}
                            override fun onProviderEnabled(p: String) {}
                            override fun onProviderDisabled(p: String) {}
                        }, android.os.Looper.getMainLooper())
                    }
                } catch (e: Exception) {
                    if (cont.isActive) cont.resume(null) {}
                }
            }
        }
        return fresh ?: lastKnown
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        audioDownloadJob?.cancel()
        audioStreamJob?.cancel()
        audioStreamJob = null
        assistantJob?.cancel()
        ambientSoundStreamJob?.cancel()
        audioPlayer.stop()
        QuranPlaybackService.activeToggleHandler = null
        QuranPlaybackService.activeStopHandler = null
        QuranPlaybackService.activeServiceErrorHandler = null
        ambientSoundEngine.release()
        pluginScope.cancel()
        methodChannel.setMethodCallHandler(null)
        qiblaChannel.setStreamHandler(null)
        audioStateChannel.setStreamHandler(null)
        audioDownloadChannel.setStreamHandler(null)
        ambientSoundChannel.setStreamHandler(null)
        assistantChannel.setStreamHandler(null)
        assistantEventSink = null
        assistantJob = null
        shortcutChannel.setStreamHandler(null)
        shortcutEventSink = null
        audioDownloadSink = null
        pendingDocumentResult?.error(
            "BACKUP_ENGINE_DETACHED",
            "The Android document service was closed.",
            null
        )
        pendingDocumentResult = null
        pendingDocumentOperation = null
        pendingBackupExportJson = null
    }

    fun onHostPaused() {
        if (::ambientSoundEngine.isInitialized) ambientSoundEngine.stopForBackground()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addActivityResultListener(this)
        binding.addOnNewIntentListener(this)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding?.removeOnNewIntentListener(this)
        activityBinding = null
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        activityBinding = binding
        binding.addActivityResultListener(this)
        binding.addOnNewIntentListener(this)
    }

    override fun onDetachedFromActivity() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding?.removeOnNewIntentListener(this)
        activityBinding = null
        activity = null
    }

    companion object {
        private const val REQ_PERMISSIONS = 7041
        private const val REQ_BACKUP_DOCUMENT = 7042
        private const val EXTRA_SHORTCUT_DESTINATION = "sakeenah_shortcut"
        private val SHORTCUT_DESTINATIONS = setOf("quran", "quran_resume", "prayer", "adhkar", "adhkar_morning", "adhkar_evening", "dhikr", "tasbih", "assistant", "habits", "khushu", "plus")
        private const val ANASQOR_PLUS_BASE_URL = "https://noor-alabad.pages.dev"
        private const val MAX_BACKUP_BYTES = 5 * 1024 * 1024
        private const val MAX_SHARE_IMAGE_BYTES = 8 * 1024 * 1024
        private val PNG_SIGNATURE = byteArrayOf(
            0x89.toByte(), 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A
        )
        private const val TANZIL_SOURCE_URL = "https://tanzil.net"
    }
}

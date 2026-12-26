package com.example.ui.screens

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.icu.util.IslamicCalendar
import android.icu.util.ULocale
import android.location.Geocoder
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Explore
import androidx.compose.material.icons.rounded.LocationOn
import androidx.compose.material.icons.rounded.MyLocation
import androidx.compose.material.icons.rounded.NotificationsActive
import androidx.compose.material.icons.rounded.RadioButtonUnchecked
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.example.core.astro.CalculationMethod
import com.example.core.astro.PrayerCalculator
import com.example.core.astro.PrayerKey
import com.example.core.i18n.AppLanguage
import com.example.core.i18n.LocalStrings
import com.example.data.model.UserProfile
import com.example.notifications.PrayerReminderScheduler
import com.example.ui.components.BentoSectionHeader
import com.example.ui.components.LiquidGlassCard
import com.example.ui.components.LiquidGlassPill
import com.example.ui.components.StatusBadge
import com.example.ui.theme.AmiriFontFamily
import com.example.ui.theme.CelestialIndigo
import com.example.ui.theme.CelestialSky
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

private data class HijriDayCell(
    val hijriDay: Int,
    val isToday: Boolean,
    val isFriday: Boolean,
    val isWhiteDay: Boolean,
    val gregorianLabel: String,
    val fullHijriLabel: String
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun PrayerQiblaScreen(
    viewModel: SakeenahViewModel
) {
    val context = LocalContext.current
    val strings = LocalStrings.current
    val glass = LocalSakeenahGlass.current

    val profileState by viewModel.profileState.collectAsStateWithLifecycle()
    val localPrefs by viewModel.localUiPrefs.collectAsStateWithLifecycle()
    val adhkar by viewModel.adhkarState.collectAsStateWithLifecycle()
    val tickMinutes by viewModel.currentTickMinutes.collectAsStateWithLifecycle()
    val habitLogsState by viewModel.habitLogsState.collectAsStateWithLifecycle()

    val profile = (profileState as? ResourceState.Success)?.data ?: UserProfile()
    val language = AppLanguage.fromCode(profile.language)
    val schedule = remember(profile.latitude, profile.longitude, profile.calculationMethod, tickMinutes / 60) {
        viewModel.computeSchedule(profile)
    }
    val nextPrayer = remember(schedule, tickMinutes) {
        PrayerCalculator.nextPrayer(schedule, tickMinutes)
    }
    val qiblaBearing = remember(profile.latitude, profile.longitude) {
        PrayerCalculator.calculateQiblaBearing(profile.latitude, profile.longitude)
    }
    val todayHabit = remember(habitLogsState) { viewModel.todayHabitLogOrDefault() }

    var showCitySheet by remember { mutableStateOf(false) }
    var locationStatus by remember { mutableStateOf<String?>(null) }
    var hijriMonthOffset by remember { mutableIntStateOf(0) }
    var selectedCell by remember { mutableStateOf<HijriDayCell?>(null) }

    val fusedLocationClient = remember(context) {
        LocationServices.getFusedLocationProviderClient(context)
    }

    fun locationPermissionDeniedMessage(): String = when (language) {
        AppLanguage.ARABIC -> "لم يتم السماح بالموقع. يمكنك اختيار المدينة يدوياً أو تفعيل الإذن من إعدادات التطبيق."
        AppLanguage.ENGLISH -> "Location permission was not granted. Choose a city manually or enable it in app settings."
        AppLanguage.TURKISH -> "Konum izni verilmedi. Şehri elle seçin veya uygulama ayarlarından izni açın."
    }

    fun locationUnavailableMessage(): String = when (language) {
        AppLanguage.ARABIC -> "تعذر تحديد موقعك الحالي. اختر مدينتك يدوياً أو حاول تحديث الموقع."
        AppLanguage.ENGLISH -> "Your current location is unavailable. Choose a city manually or retry."
        AppLanguage.TURKISH -> "Mevcut konum alınamadı. Şehri elle seçin veya yeniden deneyin."
    }

    fun applyDetectedLocation(loc: android.location.Location) {
        if (!loc.latitude.isFinite() || !loc.longitude.isFinite() ||
            loc.latitude !in -90.0..90.0 || loc.longitude !in -180.0..180.0
        ) {
            locationStatus = locationUnavailableMessage()
            return
        }

        val cityName = try {
            @Suppress("DEPRECATION")
            Geocoder(context, Locale.getDefault())
                .getFromLocation(loc.latitude, loc.longitude, 1)
                ?.firstOrNull()
                ?.let { address -> address.locality ?: address.subAdminArea ?: address.adminArea }
                ?.takeIf { it.isNotBlank() }
                ?: "Current Location"
        } catch (_: Exception) {
            "Current Location"
        }

        viewModel.updateCoordinates(cityName, loc.latitude, loc.longitude)
        locationStatus = when (language) {
            AppLanguage.ARABIC -> "تم تحديد الموقع: $cityName"
            AppLanguage.ENGLISH -> "Location detected: $cityName"
            AppLanguage.TURKISH -> "Konum belirlendi: $cityName"
        }
    }

    @SuppressLint("MissingPermission")
    fun fetchCoarseLocation() {
        locationStatus = when (language) {
            AppLanguage.ARABIC -> "جارٍ تحديد موقعك لحساب مواقيت الصلاة…"
            AppLanguage.ENGLISH -> "Detecting your location for prayer times…"
            AppLanguage.TURKISH -> "Namaz vakitleri için konumunuz belirleniyor…"
        }

        fun useLastKnownLocation() {
            try {
                fusedLocationClient.lastLocation
                    .addOnSuccessListener { lastLocation ->
                        if (lastLocation != null) applyDetectedLocation(lastLocation)
                        else locationStatus = locationUnavailableMessage()
                    }
                    .addOnFailureListener {
                        locationStatus = locationUnavailableMessage()
                    }
            } catch (_: SecurityException) {
                locationStatus = locationPermissionDeniedMessage()
            }
        }

        try {
            fusedLocationClient
                .getCurrentLocation(Priority.PRIORITY_BALANCED_POWER_ACCURACY, null)
                .addOnSuccessListener { location ->
                    if (location != null) applyDetectedLocation(location)
                    else useLastKnownLocation()
                }
                .addOnFailureListener {
                    useLastKnownLocation()
                }
        } catch (_: SecurityException) {
            locationStatus = locationPermissionDeniedMessage()
        }
    }

    val locationLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) {
            fetchCoarseLocation()
        } else {
            locationStatus = locationPermissionDeniedMessage()
        }
    }

    // Ask once when the user first opens the prayer-times feature. A visible
    // action remains available for retries after a denial or a settings change.
    LaunchedEffect(Unit) {
        val permissionGranted = ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

        if (permissionGranted) {
            fetchCoarseLocation()
        } else {
            val permissionPrefs = context.getSharedPreferences(
                "sakina_location_permission",
                Context.MODE_PRIVATE
            )
            val wasRequestedBefore = permissionPrefs.getBoolean("requested_once", false)
            if (!wasRequestedBefore) {
                permissionPrefs.edit().putBoolean("requested_once", true).apply()
                locationLauncher.launch(Manifest.permission.ACCESS_COARSE_LOCATION)
            } else {
                locationStatus = locationPermissionDeniedMessage()
            }
        }
    }

    // Real SensorManager compass azimuth
    var deviceAzimuth by remember { mutableFloatStateOf(0f) }
    var hasCompassSensor by remember { mutableStateOf(true) }

    DisposableEffect(context) {
        val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val rotationSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (rotationSensor == null) {
            hasCompassSensor = false
            onDispose { }
        } else {
            val rotationMatrix = FloatArray(9)
            val orientation = FloatArray(3)
            val listener = object : SensorEventListener {
                override fun onSensorChanged(event: SensorEvent) {
                    SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                    SensorManager.getOrientation(rotationMatrix, orientation)
                    val deg = (Math.toDegrees(orientation[0].toDouble()).toFloat() + 360f) % 360f
                    deviceAzimuth = deg
                }
                override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
            }
            sensorManager.registerListener(listener, rotationSensor, SensorManager.SENSOR_DELAY_UI)
            onDispose { sensorManager.unregisterListener(listener) }
        }
    }

    val qiblaRelativeAngle = ((qiblaBearing.toFloat() - deviceAzimuth) + 360f) % 360f
    val animatedNeedle by animateFloatAsState(
        targetValue = qiblaRelativeAngle,
        animationSpec = spring(stiffness = 220f),
        label = "qibla_needle"
    )
    val deltaFromQibla = abs(((qiblaRelativeAngle + 540f) % 360f) - 180f)
    val isFacingQibla = deltaFromQibla <= 6f
    val isTightlyAligned = hasCompassSensor && deltaFromQibla <= 3f

    LaunchedEffect(isTightlyAligned) {
        if (isTightlyAligned) {
            triggerQiblaAlignedPulse(context)
        }
    }

    val calendarData = remember(hijriMonthOffset, language) {
        buildHijriMonthGrid(hijriMonthOffset, language)
    }

    if (showCitySheet) {
        ModalBottomSheet(
            onDismissRequest = { showCitySheet = false },
            containerColor = glass.glassElevated
        ) {
            LazyColumn(
                contentPadding = PaddingValues(20.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                item {
                    Text(
                        text = strings.cityLocation,
                        style = MaterialTheme.typography.titleLarge,
                        color = glass.accentGold,
                        fontWeight = FontWeight.Bold
                    )
                    Spacer(Modifier.height(6.dp))
                }
                items(PrayerCalculator.presetCities) { city ->
                    LiquidGlassCard(
                        isGoldAccented = profile.cityName == city.nameEn,
                        onClick = {
                            viewModel.updateCityPreset(city)
                            showCitySheet = false
                        },
                        contentPadding = 14.dp
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(
                                text = "${city.localizedName(language)} (${city.nameEn})",
                                style = MaterialTheme.typography.titleMedium,
                                color = glass.textPrimary
                            )
                            StatusBadge(
                                label = city.defaultMethod.id,
                                accentColor = glass.accentGold
                            )
                        }
                    }
                }
            }
        }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize(),
        contentPadding = PaddingValues(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        // 1. Hijri Calendar & Location Row
        item {
            LiquidGlassCard(isGoldAccented = true) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Rounded.CalendarMonth, contentDescription = null, tint = glass.accentGold, modifier = Modifier.size(18.dp))
                            Spacer(Modifier.width(6.dp))
                            Text(
                                text = strings.hijriCalendar,
                                style = MaterialTheme.typography.labelLarge,
                                color = glass.accentGold
                            )
                        }
                        Spacer(Modifier.height(4.dp))
                        Text(
                            text = PrayerCalculator.formatHijriDate(language),
                            style = MaterialTheme.typography.titleLarge,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.Bold
                        )
                        if (locationStatus != null) {
                            Spacer(Modifier.height(4.dp))
                            Text(
                                text = locationStatus!!,
                                style = MaterialTheme.typography.labelMedium,
                                color = glass.textSecondary
                            )
                        }
                    }
                }
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    LiquidGlassPill(
                        text = profile.cityName,
                        icon = Icons.Rounded.LocationOn,
                        selected = true,
                        onClick = { showCitySheet = true },
                        modifier = Modifier.testTag("select_city_button")
                    )
                    LiquidGlassPill(
                        text = strings.useGpsLocation,
                        icon = Icons.Rounded.MyLocation,
                        onClick = {
                            val granted = ContextCompat.checkSelfPermission(
                                context,
                                Manifest.permission.ACCESS_COARSE_LOCATION
                            ) == PackageManager.PERMISSION_GRANTED
                            if (granted) fetchCoarseLocation()
                            else locationLauncher.launch(Manifest.permission.ACCESS_COARSE_LOCATION)
                        },
                        modifier = Modifier.testTag("detect_location_button")
                    )
                }
            }
        }

        // 2. Qibla Compass Canvas Card (Sapphire & Gold + haptic lock)
        item {
            LiquidGlassCard(isGoldAccented = isFacingQibla) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text(
                            text = strings.qiblaDirection,
                            style = MaterialTheme.typography.titleLarge,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            text = "${qiblaBearing.roundToInt()}° ${strings.qiblaDegrees}",
                            style = MaterialTheme.typography.bodyMedium,
                            color = if (isFacingQibla) CelestialSky else glass.accentGold
                        )
                    }
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        if (isFacingQibla && hasCompassSensor) {
                            StatusBadge(
                                label = when (language) {
                                    AppLanguage.ARABIC -> "باتجاه القبلة"
                                    AppLanguage.ENGLISH -> "Aligned"
                                    AppLanguage.TURKISH -> "Hizalı"
                                },
                                accentColor = CelestialSky
                            )
                        }
                        Icon(
                            imageVector = Icons.Rounded.Explore,
                            contentDescription = strings.qiblaDirection,
                            tint = if (isFacingQibla) CelestialSky else glass.accentGold
                        )
                    }
                }
                Spacer(Modifier.height(14.dp))
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(190.dp),
                    contentAlignment = Alignment.Center
                ) {
                    val ringColor = if (isFacingQibla) CelestialSky else glass.accentGold
                    val tickColor = glass.glassBorder
                    Canvas(modifier = Modifier.size(170.dp)) {
                        val center = Offset(size.width / 2f, size.height / 2f)
                        val radius = size.minDimension / 2f - 8f
                        drawCircle(
                            color = ringColor.copy(alpha = if (isFacingQibla) 0.45f else 0.25f),
                            radius = radius,
                            center = center,
                            style = Stroke(width = if (isFacingQibla) 6f else 4f)
                        )
                        drawCircle(
                            color = tickColor,
                            radius = radius * 0.72f,
                            center = center,
                            style = Stroke(width = 1.5f)
                        )
                        rotate(degrees = animatedNeedle, pivot = center) {
                            val needlePath = Path().apply {
                                moveTo(center.x, center.y - radius * 0.85f)
                                lineTo(center.x - 14f, center.y)
                                lineTo(center.x + 14f, center.y)
                                close()
                            }
                            drawPath(needlePath, color = ringColor)
                            drawCircle(color = Color.White, radius = 7f, center = center)
                        }
                    }
                }
                if (!hasCompassSensor) {
                    Text(
                        text = when (language) {
                            AppLanguage.ARABIC -> "مستشعر المغناطيسية غير متوفر — يتم عرض الاتجاه الجغرافي الثابت ${qiblaBearing.roundToInt()}° من الشمال."
                            AppLanguage.ENGLISH -> "Magnetometer unavailable — showing geographic bearing ${qiblaBearing.roundToInt()}° from North."
                            AppLanguage.TURKISH -> "Pusula sensörü bulunamadı — Kuzeyden sabit ${qiblaBearing.roundToInt()}° yönü gösteriliyor."
                        },
                        style = MaterialTheme.typography.labelMedium,
                        color = glass.textMuted
                    )
                }
            }
        }

        // 3. Interactive Monthly Hijri Calendar Grid
        item {
            LiquidGlassCard(modifier = Modifier.testTag("hijri_month_calendar_card")) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    IconButton(
                        onClick = {
                            hijriMonthOffset -= 1
                            selectedCell = null
                        },
                        modifier = Modifier.minimumInteractiveComponentSize()
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Rounded.KeyboardArrowLeft,
                            contentDescription = "Previous month",
                            tint = glass.accentGold
                        )
                    }
                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(
                            text = calendarData.first,
                            style = MaterialTheme.typography.titleMedium,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            text = when (language) {
                                AppLanguage.ARABIC -> "تقويم أم القرى التفاعلي"
                                AppLanguage.ENGLISH -> "Interactive Hijri Month"
                                AppLanguage.TURKISH -> "Etkileşimli Hicri Takvim"
                            },
                            style = MaterialTheme.typography.labelSmall,
                            color = glass.textSecondary
                        )
                    }
                    IconButton(
                        onClick = {
                            hijriMonthOffset += 1
                            selectedCell = null
                        },
                        modifier = Modifier.minimumInteractiveComponentSize()
                    ) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Rounded.KeyboardArrowRight,
                            contentDescription = "Next month",
                            tint = glass.accentGold
                        )
                    }
                }

                Spacer(Modifier.height(10.dp))

                val weekdayLabels = when (language) {
                    AppLanguage.ARABIC -> listOf("ح", "ن", "ث", "ر", "خ", "ج", "س")
                    AppLanguage.ENGLISH -> listOf("Su", "Mo", "Tu", "We", "Th", "Fr", "Sa")
                    AppLanguage.TURKISH -> listOf("Pz", "Pt", "Sa", "Ça", "Pe", "Cu", "Ct")
                }
                Row(modifier = Modifier.fillMaxWidth()) {
                    weekdayLabels.forEach { w ->
                        Text(
                            text = w,
                            style = MaterialTheme.typography.labelSmall,
                            color = glass.textMuted,
                            textAlign = TextAlign.Center,
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                Spacer(Modifier.height(6.dp))

                val leadingBlanks = calendarData.second
                val days = calendarData.third
                val totalSlots = leadingBlanks + days.size
                val rows = (totalSlots + 6) / 7
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    for (r in 0 until rows) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                        ) {
                            for (c in 0 until 7) {
                                val slotIdx = r * 7 + c
                                val dayIdx = slotIdx - leadingBlanks
                                val cell = days.getOrNull(dayIdx)
                                if (cell == null) {
                                    Box(modifier = Modifier.weight(1f).aspectRatio(1f))
                                } else {
                                    val isSelected = selectedCell?.hijriDay == cell.hijriDay
                                    val bg = when {
                                        cell.isToday -> glass.accentGold.copy(alpha = 0.28f)
                                        isSelected -> CelestialSky.copy(alpha = 0.24f)
                                        cell.isWhiteDay -> CelestialIndigo.copy(alpha = 0.16f)
                                        else -> Color.Transparent
                                    }
                                    val border = when {
                                        cell.isToday -> glass.accentGold
                                        isSelected -> CelestialSky
                                        cell.isFriday -> CelestialSky.copy(alpha = 0.45f)
                                        else -> glass.glassBorder.copy(alpha = 0.35f)
                                    }
                                    Box(
                                        modifier = Modifier
                                            .weight(1f)
                                            .aspectRatio(1f)
                                            .clip(RoundedCornerShape(10.dp))
                                            .background(bg)
                                            .border(1.dp, border, RoundedCornerShape(10.dp))
                                            .clickable { selectedCell = cell },
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                            Text(
                                                text = cell.hijriDay.toString(),
                                                style = MaterialTheme.typography.labelMedium,
                                                color = if (cell.isToday) glass.accentGold else glass.textPrimary,
                                                fontWeight = if (cell.isToday || cell.isWhiteDay) FontWeight.Bold else FontWeight.Medium
                                            )
                                            if (cell.isWhiteDay || cell.isFriday) {
                                                Box(
                                                    modifier = Modifier
                                                        .size(4.dp)
                                                        .clip(CircleShape)
                                                        .background(if (cell.isWhiteDay) GoldLuminous else CelestialSky)
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Spacer(Modifier.height(10.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    CalendarLegendDot(
                        color = glass.accentGold,
                        label = when (language) {
                            AppLanguage.ARABIC -> "اليوم"
                            AppLanguage.ENGLISH -> "Today"
                            AppLanguage.TURKISH -> "Bugün"
                        }
                    )
                    CalendarLegendDot(
                        color = CelestialIndigo,
                        label = when (language) {
                            AppLanguage.ARABIC -> "الأيام البيض ١٣-١٥"
                            AppLanguage.ENGLISH -> "White Days 13-15"
                            AppLanguage.TURKISH -> "Eyyâm-ı Bîz 13-15"
                        }
                    )
                    CalendarLegendDot(
                        color = CelestialSky,
                        label = when (language) {
                            AppLanguage.ARABIC -> "الجمعة"
                            AppLanguage.ENGLISH -> "Friday"
                            AppLanguage.TURKISH -> "Cuma"
                        }
                    )
                }

                if (selectedCell != null) {
                    val chosen = selectedCell!!
                    Spacer(Modifier.height(10.dp))
                    LiquidGlassCard(contentPadding = 12.dp, isGoldAccented = chosen.isToday || chosen.isWhiteDay) {
                        Text(
                            text = "${chosen.fullHijriLabel}  •  ${chosen.gregorianLabel}",
                            style = MaterialTheme.typography.bodyMedium,
                            color = glass.textPrimary,
                            fontWeight = FontWeight.SemiBold
                        )
                        val note = buildList {
                            if (chosen.isWhiteDay) {
                                add(
                                    when (language) {
                                        AppLanguage.ARABIC -> "من الأيام البيض المستحب صيامها"
                                        AppLanguage.ENGLISH -> "Sunnah White Day (recommended fast)"
                                        AppLanguage.TURKISH -> "Eyyâm-ı Bîz (Sünnet oruç günü)"
                                    }
                                )
                            }
                            if (chosen.isFriday) {
                                add(
                                    when (language) {
                                        AppLanguage.ARABIC -> "يوم الجمعة المبارك — سورة الكهف"
                                        AppLanguage.ENGLISH -> "Blessed Jumu'ah — Surah Al-Kahf"
                                        AppLanguage.TURKISH -> "Mübarek Cuma — Kehf Suresi"
                                    }
                                )
                            }
                        }.joinToString(" • ")
                        if (note.isNotBlank()) {
                            Spacer(Modifier.height(4.dp))
                            Text(
                                text = note,
                                style = MaterialTheme.typography.labelMedium,
                                color = glass.accentGold
                            )
                        }
                    }
                }
            }
        }

        // 4. Prayer Times & Calculation Method Selector
        item {
            BentoSectionHeader(title = strings.dailyPrayerTimes)
            Spacer(Modifier.height(8.dp))
            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                items(CalculationMethod.entries) { method ->
                    val active = profile.calculationMethod == method.id
                    LiquidGlassPill(
                        text = method.localizedName(language),
                        selected = active,
                        onClick = {
                            viewModel.updateCalculationMethod(method)
                            val updatedSchedule = PrayerCalculator.calculateToday(
                                profile.latitude,
                                profile.longitude,
                                method
                            )
                            PrayerReminderScheduler.scheduleDailyReminders(
                                context,
                                updatedSchedule,
                                language,
                                profile.notificationsEnabled
                            )
                        }
                    )
                }
            }
        }

        item {
            LiquidGlassCard {
                val rows = listOf(
                    Triple(PrayerKey.FAJR, schedule.fajrMinutes, todayHabit.fajrDone),
                    Triple(PrayerKey.SUNRISE, schedule.sunriseMinutes, false),
                    Triple(PrayerKey.DHUHR, schedule.dhuhrMinutes, todayHabit.dhuhrDone),
                    Triple(PrayerKey.ASR, schedule.asrMinutes, todayHabit.asrDone),
                    Triple(PrayerKey.MAGHRIB, schedule.maghribMinutes, todayHabit.maghribDone),
                    Triple(PrayerKey.ISHA, schedule.ishaMinutes, todayHabit.ishaDone)
                )
                rows.forEachIndexed { idx, (key, mins, done) ->
                    val isNext = key == nextPrayer.key
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .then(
                                if (key != PrayerKey.SUNRISE) {
                                    Modifier
                                        .minimumInteractiveComponentSize()
                                        .clickable { viewModel.toggleTodayPrayer(key) }
                                } else Modifier
                            )
                            .padding(vertical = 8.dp, horizontal = 6.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            if (key != PrayerKey.SUNRISE) {
                                Icon(
                                    imageVector = if (done) Icons.Rounded.CheckCircle else Icons.Rounded.RadioButtonUnchecked,
                                    contentDescription = prayerLocalizedName(key, strings),
                                    tint = if (done) CelestialSky else glass.textMuted,
                                    modifier = Modifier.size(22.dp)
                                )
                                Spacer(Modifier.width(10.dp))
                            } else {
                                Spacer(Modifier.width(32.dp))
                            }
                            Text(
                                text = prayerLocalizedName(key, strings),
                                style = MaterialTheme.typography.titleMedium,
                                color = if (isNext) glass.accentGold else glass.textPrimary,
                                fontWeight = if (isNext) FontWeight.Bold else FontWeight.Medium
                            )
                        }
                        Text(
                            text = PrayerCalculator.formatMinutes(mins),
                            style = MaterialTheme.typography.titleMedium,
                            color = if (isNext) glass.accentGold else glass.textSecondary,
                            fontWeight = if (isNext) FontWeight.Bold else FontWeight.Normal
                        )
                    }
                    if (idx < rows.lastIndex) {
                        Spacer(Modifier.height(2.dp))
                    }
                }
            }
        }

        // 5. Friday Al-Kahf & Post-Prayer Adhkar
        item {
            LiquidGlassCard {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                        Icon(Icons.Rounded.NotificationsActive, contentDescription = null, tint = glass.accentGold)
                        Spacer(Modifier.width(10.dp))
                        Text(
                            text = strings.fridayReminder,
                            style = MaterialTheme.typography.titleMedium,
                            color = glass.textPrimary
                        )
                    }
                    Switch(
                        checked = localPrefs.fridayReminderEnabled,
                        onCheckedChange = { viewModel.setFridayReminder(it) },
                        colors = SwitchDefaults.colors(checkedThumbColor = GoldLuminous)
                    )
                }
            }
        }

        item {
            BentoSectionHeader(title = strings.postPrayerAdhkar)
        }
        items(adhkar.filter { it.category == "POST_PRAYER" }, key = { it.id }) { dhikr ->
            LiquidGlassCard {
                Text(
                    text = dhikr.titleAr,
                    style = MaterialTheme.typography.titleMedium,
                    color = glass.accentGold,
                    fontWeight = FontWeight.Bold
                )
                Spacer(Modifier.height(6.dp))
                Text(
                    text = dhikr.arabicText,
                    fontFamily = AmiriFontFamily,
                    style = MaterialTheme.typography.titleLarge,
                    color = glass.textPrimary
                )
                Spacer(Modifier.height(6.dp))
                StatusBadge(
                    label = "${dhikr.sourceCitation} • ${dhikr.authenticityGrade}",
                    accentColor = CelestialSky
                )
            }
        }

        item { Spacer(Modifier.height(84.dp)) }
    }
}

@Composable
private fun CalendarLegendDot(color: Color, label: String) {
    val glass = LocalSakeenahGlass.current
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(5.dp)) {
        Box(
            modifier = Modifier
                .size(8.dp)
                .clip(CircleShape)
                .background(color)
        )
        Text(
            text = label,
            style = MaterialTheme.typography.labelSmall,
            color = glass.textSecondary
        )
    }
}

private fun buildHijriMonthGrid(
    monthOffset: Int,
    language: AppLanguage
): Triple<String, Int, List<HijriDayCell>> {
    val todayCal = IslamicCalendar(ULocale("@calendar=islamic-umalqura"))
    val todayYear = todayCal.get(IslamicCalendar.YEAR)
    val todayMonth = todayCal.get(IslamicCalendar.MONTH)
    val todayDay = todayCal.get(IslamicCalendar.DAY_OF_MONTH)

    val monthCal = IslamicCalendar(ULocale("@calendar=islamic-umalqura"))
    monthCal.set(IslamicCalendar.DAY_OF_MONTH, 1)
    monthCal.add(IslamicCalendar.MONTH, monthOffset)

    val targetYear = monthCal.get(IslamicCalendar.YEAR)
    val targetMonth = monthCal.get(IslamicCalendar.MONTH)
    val daysInMonth = monthCal.getActualMaximum(IslamicCalendar.DAY_OF_MONTH)
    val firstDayOfWeek = (monthCal.get(IslamicCalendar.DAY_OF_WEEK) - Calendar.SUNDAY + 7) % 7

    val monthsAr = listOf(
        "محرم", "صفر", "ربيع الأول", "ربيع الآخر",
        "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان",
        "رمضان", "شوال", "ذو القعدة", "ذو الحجة"
    )
    val monthsEn = listOf(
        "Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani",
        "Jumada al-Ula", "Jumada al-Akhirah", "Rajab", "Sha'ban",
        "Ramadan", "Shawwal", "Dhu al-Qi'dah", "Dhu al-Hijjah"
    )
    val monthsTr = listOf(
        "Muharrem", "Safer", "Rebiülevvel", "Rebiülahir",
        "Cemaziyelevvel", "Cemaziyelahir", "Recep", "Şaban",
        "Ramazan", "Şevval", "Zilkade", "Zilhicce"
    )
    val monthName = when (language) {
        AppLanguage.ARABIC -> monthsAr.getOrElse(targetMonth) { "" }
        AppLanguage.ENGLISH -> monthsEn.getOrElse(targetMonth) { "" }
        AppLanguage.TURKISH -> monthsTr.getOrElse(targetMonth) { "" }
    }
    val suffix = when (language) {
        AppLanguage.ARABIC -> "هـ"
        AppLanguage.ENGLISH -> "AH"
        AppLanguage.TURKISH -> "H"
    }
    val headerTitle = "$monthName $targetYear $suffix"

    val gregFmt = SimpleDateFormat("d MMM yyyy", Locale.getDefault())
    val cells = (1..daysInMonth).map { dayNum ->
        val dayCal = IslamicCalendar(ULocale("@calendar=islamic-umalqura")).apply {
            set(IslamicCalendar.YEAR, targetYear)
            set(IslamicCalendar.MONTH, targetMonth)
            set(IslamicCalendar.DAY_OF_MONTH, dayNum)
        }
        val isToday = targetYear == todayYear && targetMonth == todayMonth && dayNum == todayDay
        val isFriday = dayCal.get(IslamicCalendar.DAY_OF_WEEK) == Calendar.FRIDAY
        HijriDayCell(
            hijriDay = dayNum,
            isToday = isToday,
            isFriday = isFriday,
            isWhiteDay = dayNum in 13..15,
            gregorianLabel = gregFmt.format(Date(dayCal.timeInMillis)),
            fullHijriLabel = "$dayNum $monthName $targetYear $suffix"
        )
    }

    return Triple(headerTitle, firstDayOfWeek, cells)
}

@Suppress("DEPRECATION")
private fun triggerQiblaAlignedPulse(context: Context) {
    try {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            vm?.defaultVibrator
        } else {
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        if (vibrator?.hasVibrator() == true) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createOneShot(28L, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                vibrator.vibrate(28L)
            }
        }
    } catch (_: Exception) {
    }
}

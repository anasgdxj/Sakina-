package com.example.ui.screens

import android.Manifest
import android.annotation.SuppressLint
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Geocoder
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Explore
import androidx.compose.material.icons.rounded.LocationOn
import androidx.compose.material.icons.rounded.MyLocation
import androidx.compose.material.icons.rounded.NotificationsActive
import androidx.compose.material.icons.rounded.RadioButtonUnchecked
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.minimumInteractiveComponentSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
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
import com.example.ui.theme.EmeraldBright
import com.example.ui.theme.GoldLuminous
import com.example.ui.theme.LocalSakeenahGlass
import com.example.ui.viewmodel.ResourceState
import com.example.ui.viewmodel.SakeenahViewModel
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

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

    val fusedLocationClient = remember(context) {
        LocationServices.getFusedLocationProviderClient(context)
    }

    @SuppressLint("MissingPermission")
    fun fetchCoarseLocation() {
        fusedLocationClient.getCurrentLocation(Priority.PRIORITY_BALANCED_POWER_ACCURACY, null)
            .addOnSuccessListener { loc ->
                if (loc != null) {
                    val cityName = try {
                        @Suppress("DEPRECATION")
                        Geocoder(context, Locale.getDefault())
                            .getFromLocation(loc.latitude, loc.longitude, 1)
                            ?.firstOrNull()?.locality ?: "Current Location"
                    } catch (_: Exception) {
                        "Current Location"
                    }
                    viewModel.updateCoordinates(cityName, loc.latitude, loc.longitude)
                    locationStatus = "$cityName (${String.format(Locale.US, "%.2f, %.2f", loc.latitude, loc.longitude)})"
                } else {
                    locationStatus = "Location unavailable; choose a city preset below."
                }
            }
            .addOnFailureListener {
                locationStatus = "Unable to detect GPS; choose a city preset."
            }
    }

    val locationLauncher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) {
            fetchCoarseLocation()
        } else {
            locationStatus = "Location permission declined — select city manually."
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
    val isFacingQibla = abs(((qiblaRelativeAngle + 540f) % 360f) - 180f) <= 8f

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

        // 2. Qibla Compass Canvas Card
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
                            color = if (isFacingQibla) EmeraldBright else glass.accentGold
                        )
                    }
                    Icon(
                        imageVector = Icons.Rounded.Explore,
                        contentDescription = strings.qiblaDirection,
                        tint = if (isFacingQibla) EmeraldBright else glass.accentGold
                    )
                }
                Spacer(Modifier.height(14.dp))
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(190.dp),
                    contentAlignment = Alignment.Center
                ) {
                    val ringColor = if (isFacingQibla) EmeraldBright else glass.accentGold
                    val tickColor = glass.glassBorder
                    Canvas(modifier = Modifier.size(170.dp)) {
                        val center = Offset(size.width / 2f, size.height / 2f)
                        val radius = size.minDimension / 2f - 8f
                        drawCircle(
                            color = ringColor.copy(alpha = 0.25f),
                            radius = radius,
                            center = center,
                            style = Stroke(width = 4f)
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
                        text = "Magnetometer unavailable on this device — showing static bearing ${qiblaBearing.roundToInt()}° from North.",
                        style = MaterialTheme.typography.labelMedium,
                        color = glass.textMuted
                    )
                }
            }
        }

        // 3. Prayer Times & Calculation Method Selector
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
                                context = context,
                                schedule = updatedSchedule,
                                language = language,
                                enabled = profile.notificationsEnabled,
                                latitude = profile.latitude,
                                longitude = profile.longitude,
                                calculationMethodId = method.id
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
                                    tint = if (done) EmeraldBright else glass.textMuted,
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

        // 4. Friday Al-Kahf & Post-Prayer Adhkar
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
                    accentColor = EmeraldBright
                )
            }
        }

        item { Spacer(Modifier.height(84.dp)) }
    }
}

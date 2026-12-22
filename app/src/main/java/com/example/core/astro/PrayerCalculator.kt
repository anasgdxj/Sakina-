package com.example.core.astro

import android.icu.util.IslamicCalendar
import android.icu.util.ULocale
import com.example.core.i18n.AppLanguage
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.asin
import kotlin.math.atan
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.tan

enum class CalculationMethod(
    val id: String,
    val nameAr: String,
    val nameEn: String,
    val nameTr: String,
    val fajrAngle: Double,
    val ishaAngle: Double?,
    val ishaFixedMinutesAfterMaghrib: Int? = null
) {
    UMM_AL_QURA("UMM_AL_QURA", "أم القرى (مكة)", "Umm al-Qura", "Ümmü'l-Kura", 18.5, null, 90),
    MWL("MWL", "رابطة العالم الإسلامي", "Muslim World League", "Dünya İslam Birliği", 18.0, 17.0),
    ISNA("ISNA", "أمريكا الشمالية (ISNA)", "ISNA (North America)", "ISNA (Kuzey Amerika)", 15.0, 15.0),
    EGYPT("EGYPT", "الهيئة المصرية العامة", "Egyptian General Authority", "Mısır Genel Kurumu", 19.5, 17.5),
    DIYANET("DIYANET", "رئاسة الشؤون الدينية التركية", "Diyanet (Turkey)", "Diyanet İşleri", 18.0, 17.0),
    KARACHI("KARACHI", "جامعة كراتشي", "Univ. of Islamic Sciences, Karachi", "Karaçi Üniversitesi", 18.0, 18.0);

    fun localizedName(language: AppLanguage): String = when (language) {
        AppLanguage.ARABIC -> nameAr
        AppLanguage.ENGLISH -> nameEn
        AppLanguage.TURKISH -> nameTr
    }

    companion object {
        fun fromId(id: String?): CalculationMethod =
            entries.firstOrNull { it.id == id } ?: UMM_AL_QURA
    }
}

enum class PrayerKey {
    FAJR, SUNRISE, DHUHR, ASR, MAGHRIB, ISHA
}

data class DailyPrayerSchedule(
    val fajrMinutes: Int,
    val sunriseMinutes: Int,
    val dhuhrMinutes: Int,
    val asrMinutes: Int,
    val maghribMinutes: Int,
    val ishaMinutes: Int
) {
    fun minutesFor(key: PrayerKey): Int = when (key) {
        PrayerKey.FAJR -> fajrMinutes
        PrayerKey.SUNRISE -> sunriseMinutes
        PrayerKey.DHUHR -> dhuhrMinutes
        PrayerKey.ASR -> asrMinutes
        PrayerKey.MAGHRIB -> maghribMinutes
        PrayerKey.ISHA -> ishaMinutes
    }
}

data class NextPrayerInfo(
    val key: PrayerKey,
    val targetMinutesTodayOrTomorrow: Int,
    val remainingMinutes: Int,
    val isTomorrow: Boolean
)

data class CityPreset(
    val nameAr: String,
    val nameEn: String,
    val nameTr: String,
    val latitude: Double,
    val longitude: Double,
    val defaultMethod: CalculationMethod
) {
    fun localizedName(language: AppLanguage): String = when (language) {
        AppLanguage.ARABIC -> nameAr
        AppLanguage.ENGLISH -> nameEn
        AppLanguage.TURKISH -> nameTr
    }
}

object PrayerCalculator {

    private const val KAABA_LAT = 21.422487
    private const val KAABA_LNG = 39.826206

    val presetCities = listOf(
        CityPreset("مكة المكرمة", "Makkah", "Mekke", 21.4225, 39.8262, CalculationMethod.UMM_AL_QURA),
        CityPreset("المدينة المنورة", "Madinah", "Medine", 24.4672, 39.6111, CalculationMethod.UMM_AL_QURA),
        CityPreset("الرياض", "Riyadh", "Riyad", 24.7136, 46.6753, CalculationMethod.UMM_AL_QURA),
        CityPreset("القاهرة", "Cairo", "Kahire", 30.0444, 31.2357, CalculationMethod.EGYPT),
        CityPreset("إسطنبول", "Istanbul", "İstanbul", 41.0082, 28.9784, CalculationMethod.DIYANET),
        CityPreset("دبي", "Dubai", "Dubai", 25.2048, 55.2708, CalculationMethod.UMM_AL_QURA),
        CityPreset("عمّان", "Amman", "Amman", 31.9454, 35.9284, CalculationMethod.MWL),
        CityPreset("القدس", "Jerusalem", "Kudüs", 31.7683, 35.2137, CalculationMethod.MWL),
        CityPreset("لندن", "London", "Londra", 51.5072, -0.1276, CalculationMethod.MWL),
        CityPreset("نيويورك", "New York", "New York", 40.7128, -74.0060, CalculationMethod.ISNA),
        CityPreset("كوالالمبور", "Kuala Lumpur", "Kuala Lumpur", 3.1390, 101.6869, CalculationMethod.MWL),
        CityPreset("كراتشي", "Karachi", "Karaçi", 24.8607, 67.0011, CalculationMethod.KARACHI)
    )

    fun calculateQiblaBearing(latitude: Double, longitude: Double): Double {
        val phi1 = Math.toRadians(latitude)
        val phi2 = Math.toRadians(KAABA_LAT)
        val deltaLambda = Math.toRadians(KAABA_LNG - longitude)
        val y = sin(deltaLambda) * cos(phi2)
        val x = cos(phi1) * sin(phi2) - sin(phi1) * cos(phi2) * cos(deltaLambda)
        val bearing = Math.toDegrees(atan2(y, x))
        return (bearing + 360.0) % 360.0
    }

    fun calculatePrayerTimes(
        year: Int,
        month: Int, // 1..12
        day: Int,
        latitude: Double,
        longitude: Double,
        timeZoneOffsetHours: Double,
        method: CalculationMethod,
        hanafiAsr: Boolean = false
    ): DailyPrayerSchedule {
        val jd = julianDate(year, month, day) - longitude / (15.0 * 24.0)
        val (decl, eqTime) = sunPosition(jd + 0.5)

        val transit = 12.0 + timeZoneOffsetHours - longitude / 15.0 - eqTime
        val sunriseAngle = 0.8333
        val sunsetAngle = 0.8333

        val sunriseDiff = hourAngle(latitude, decl, sunriseAngle)
        val sunrise = transit - sunriseDiff
        val sunset = transit + hourAngle(latitude, decl, sunsetAngle)

        val fajrDiff = hourAngle(latitude, decl, method.fajrAngle)
        val fajr = transit - fajrDiff

        val asrFactor = if (hanafiAsr) 2.0 else 1.0
        val asrAlt = Math.toDegrees(atan(1.0 / (asrFactor + tan(Math.toRadians(abs(latitude - decl))))))
        val asrDiff = hourAngle(latitude, decl, -asrAlt)
        val asr = transit + asrDiff

        val maghrib = sunset + (2.0 / 60.0) // standard 2 min safety margin
        val isha = if (method.ishaFixedMinutesAfterMaghrib != null) {
            maghrib + method.ishaFixedMinutesAfterMaghrib / 60.0
        } else {
            val ishaAngle = method.ishaAngle ?: 17.0
            transit + hourAngle(latitude, decl, ishaAngle)
        }

        return DailyPrayerSchedule(
            fajrMinutes = hoursToMinutes(fajr),
            sunriseMinutes = hoursToMinutes(sunrise),
            dhuhrMinutes = hoursToMinutes(transit + 2.0 / 60.0),
            asrMinutes = hoursToMinutes(asr),
            maghribMinutes = hoursToMinutes(maghrib),
            ishaMinutes = hoursToMinutes(isha)
        )
    }

    fun calculateToday(
        latitude: Double,
        longitude: Double,
        method: CalculationMethod,
        calendar: Calendar = Calendar.getInstance()
    ): DailyPrayerSchedule {
        val tzOffset = calendar.timeZone.getOffset(calendar.timeInMillis) / 3_600_000.0
        return calculatePrayerTimes(
            year = calendar.get(Calendar.YEAR),
            month = calendar.get(Calendar.MONTH) + 1,
            day = calendar.get(Calendar.DAY_OF_MONTH),
            latitude = latitude,
            longitude = longitude,
            timeZoneOffsetHours = tzOffset,
            method = method
        )
    }

    fun nextPrayer(schedule: DailyPrayerSchedule, nowMinutes: Int): NextPrayerInfo {
        val order = listOf(
            PrayerKey.FAJR to schedule.fajrMinutes,
            PrayerKey.SUNRISE to schedule.sunriseMinutes,
            PrayerKey.DHUHR to schedule.dhuhrMinutes,
            PrayerKey.ASR to schedule.asrMinutes,
            PrayerKey.MAGHRIB to schedule.maghribMinutes,
            PrayerKey.ISHA to schedule.ishaMinutes
        )
        for ((key, min) in order) {
            if (min > nowMinutes) {
                return NextPrayerInfo(
                    key = key,
                    targetMinutesTodayOrTomorrow = min,
                    remainingMinutes = min - nowMinutes,
                    isTomorrow = false
                )
            }
        }
        val tomorrowFajr = schedule.fajrMinutes + 24 * 60
        return NextPrayerInfo(
            key = PrayerKey.FAJR,
            targetMinutesTodayOrTomorrow = schedule.fajrMinutes,
            remainingMinutes = tomorrowFajr - nowMinutes,
            isTomorrow = true
        )
    }

    fun formatMinutes(minutes: Int, use24Hour: Boolean = true): String {
        val norm = ((minutes % 1440) + 1440) % 1440
        val h = norm / 60
        val m = norm % 60
        return if (use24Hour) {
            String.format(Locale.US, "%02d:%02d", h, m)
        } else {
            val h12 = if (h % 12 == 0) 12 else h % 12
            val suffix = if (h < 12) "AM" else "PM"
            String.format(Locale.US, "%d:%02d %s", h12, m, suffix)
        }
    }

    fun formatRemaining(remainingMinutes: Int, language: AppLanguage): String {
        val h = remainingMinutes / 60
        val m = remainingMinutes % 60
        return when (language) {
            AppLanguage.ARABIC -> if (h > 0) "${h} س ${m} د" else "${m} دقيقة"
            AppLanguage.ENGLISH -> if (h > 0) "${h}h ${m}m" else "${m}m"
            AppLanguage.TURKISH -> if (h > 0) "${h} sa ${m} dk" else "${m} dk"
        }
    }

    fun formatHijriDate(language: AppLanguage, calendar: Calendar = Calendar.getInstance()): String {
        val hijri = IslamicCalendar(ULocale("@calendar=islamic-umalqura"))
        hijri.timeInMillis = calendar.timeInMillis
        val day = hijri.get(IslamicCalendar.DAY_OF_MONTH)
        val monthIdx = hijri.get(IslamicCalendar.MONTH)
        val year = hijri.get(IslamicCalendar.YEAR)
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
            AppLanguage.ARABIC -> monthsAr.getOrElse(monthIdx) { "" }
            AppLanguage.ENGLISH -> monthsEn.getOrElse(monthIdx) { "" }
            AppLanguage.TURKISH -> monthsTr.getOrElse(monthIdx) { "" }
        }
        return when (language) {
            AppLanguage.ARABIC -> "$day $monthName $year هـ"
            AppLanguage.ENGLISH -> "$day $monthName $year AH"
            AppLanguage.TURKISH -> "$day $monthName $year H"
        }
    }

    fun currentTimeGreeting(language: AppLanguage, hour: Int): String = when {
        hour in 4..11 -> when (language) {
            AppLanguage.ARABIC -> "صباح السكينة والبركة"
            AppLanguage.ENGLISH -> "Peaceful Morning"
            AppLanguage.TURKISH -> "Hayırlı Sabahlar"
        }
        hour in 12..16 -> when (language) {
            AppLanguage.ARABIC -> "طاب يومك بذكر الله"
            AppLanguage.ENGLISH -> "Blessed Afternoon"
            AppLanguage.TURKISH -> "Hayırlı Günler"
        }
        hour in 17..20 -> when (language) {
            AppLanguage.ARABIC -> "مساء الطمأنينة والذكر"
            AppLanguage.ENGLISH -> "Serene Evening"
            AppLanguage.TURKISH -> "Hayırlı Akşamlar"
        }
        else -> when (language) {
            AppLanguage.ARABIC -> "سكون الليل ومناجاة الله"
            AppLanguage.ENGLISH -> "Tranquil Night"
            AppLanguage.TURKISH -> "Huzurlu Geceler"
        }
    }

    private fun julianDate(year: Int, month: Int, day: Int): Double {
        var y = year
        var m = month
        if (m <= 2) {
            y -= 1
            m += 12
        }
        val a = floor(y / 100.0)
        val b = 2 - a + floor(a / 4.0)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + day + b - 1524.5
    }

    private fun sunPosition(jd: Double): Pair<Double, Double> {
        val d = jd - 2451545.0
        val g = fixAngle(357.529 + 0.98560028 * d)
        val q = fixAngle(280.459 + 0.98564736 * d)
        val l = fixAngle(q + 1.915 * sin(Math.toRadians(g)) + 0.020 * sin(Math.toRadians(2 * g)))
        val e = 23.439 - 0.00000036 * d
        val ra = Math.toDegrees(atan2(cos(Math.toRadians(e)) * sin(Math.toRadians(l)), cos(Math.toRadians(l)))) / 15.0
        val decl = Math.toDegrees(asin(sin(Math.toRadians(e)) * sin(Math.toRadians(l))))
        val eqTime = q / 15.0 - fixHour(ra)
        return decl to eqTime
    }

    private fun hourAngle(lat: Double, decl: Double, angle: Double): Double {
        val num = -sin(Math.toRadians(angle)) - sin(Math.toRadians(lat)) * sin(Math.toRadians(decl))
        val den = cos(Math.toRadians(lat)) * cos(Math.toRadians(decl))
        val cosVal = (num / den).coerceIn(-1.0, 1.0)
        return Math.toDegrees(acos(cosVal)) / 15.0
    }

    private fun fixAngle(a: Double): Double = (a % 360.0 + 360.0) % 360.0
    private fun fixHour(h: Double): Double = (h % 24.0 + 24.0) % 24.0
    private fun hoursToMinutes(h: Double): Int = (fixHour(h) * 60.0).roundToInt() % 1440

    fun isFriday(calendar: Calendar = Calendar.getInstance()): Boolean =
        calendar.get(Calendar.DAY_OF_WEEK) == Calendar.FRIDAY

    fun currentMinutesOfDay(calendar: Calendar = Calendar.getInstance()): Int =
        calendar.get(Calendar.HOUR_OF_DAY) * 60 + calendar.get(Calendar.MINUTE)
}

package com.example.core.astro

import android.icu.util.IslamicCalendar
import java.util.Calendar
import java.util.TimeZone
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.roundToInt

enum class LunarPhaseKind(val labelArabic: String, val reflectionArabic: String) {
    NEW_MOON("محاق", "بدايةُ شهرٍ جديدٍ وتجدّد النية"),
    WAXING_CRESCENT("هلال أول الشهر", "نورٌ وليد يبشّر بالخير والزيادة"),
    FIRST_QUARTER("تربيع أول", "نصف إشراقةٍ تدعو للثبات على الطاعة"),
    WAXING_GIBBOUS("أحدب متزايد", "اقترابٌ من ليالي البيض المباركة"),
    FULL_MOON("بدر مكتمل", "ذروةُ الضياء في قلب الأيام البيض"),
    WANING_GIBBOUS("أحدب متناقص", "هدوءٌ وتأمل وشكرٌ على التمام"),
    LAST_QUARTER("تربيع ثانٍ", "محاسبةٌ هادئة في النصف الأخير"),
    WANING_CRESCENT("هلال آخر الشهر", "استعدادٌ لوداع الشهر بالاستغفار")
}

data class HijriDayEntry(
    val hijriDay: Int,
    val dayOfWeekCalendar: Int,
    val isToday: Boolean,
    val isWhiteDay: Boolean,
    val isSunnahFastingDay: Boolean,
    val specialOccasionArabic: String? = null
)

data class HijriLunarSnapshot(
    val hijriDay: Int,
    val hijriMonthIndex: Int, // 0..11
    val hijriMonthNameArabic: String,
    val hijriYear: Int,
    val formattedHijriArabic: String,
    val phaseFraction: Float, // 0f = New Moon, 0.5f = Full Moon, 1f = New Moon
    val illuminationPercent: Int,
    val phaseKind: LunarPhaseKind,
    val isWhiteDayToday: Boolean,
    val isMondayOrThursday: Boolean,
    val upcomingVirtuousHighlights: List<String>,
    val monthGrid: List<HijriDayEntry>
)

object HijriLunarEngine {

    private val hijriMonthsArabic = listOf(
        "محرم", "صفر", "ربيع الأول", "ربيع الآخر",
        "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان",
        "رمضان", "شوال", "ذو القعدة", "ذو الحجة"
    )

    private const val SYNODIC_MONTH_DAYS = 29.53058867
    // Known Astronomical New Moon: 2000-01-06 18:14 UTC
    private const val REF_NEW_MOON_UTC_MILLIS = 947182440000L

    fun computeSnapshot(nowMillis: Long = System.currentTimeMillis()): HijriLunarSnapshot {
        val (hDay, hMonthIdx, hYear) = extractHijriDate(nowMillis)
        val calNow = Calendar.getInstance().apply { timeInMillis = nowMillis }
        val todayDow = calNow.get(Calendar.DAY_OF_WEEK)

        val daysSinceRef = (nowMillis - REF_NEW_MOON_UTC_MILLIS) / 86_400_000.0
        val cyclePos = (daysSinceRef / SYNODIC_MONTH_DAYS) - floor(daysSinceRef / SYNODIC_MONTH_DAYS)
        val phaseFrac = cyclePos.toFloat().coerceIn(0f, 1f)
        val illumination = ((1.0 - cos(2.0 * PI * phaseFrac)) * 50.0).roundToInt().coerceIn(0, 100)

        val phaseKind = when {
            phaseFrac < 0.04f || phaseFrac > 0.96f -> LunarPhaseKind.NEW_MOON
            phaseFrac < 0.21f -> LunarPhaseKind.WAXING_CRESCENT
            phaseFrac < 0.29f -> LunarPhaseKind.FIRST_QUARTER
            phaseFrac < 0.46f -> LunarPhaseKind.WAXING_GIBBOUS
            phaseFrac < 0.55f -> LunarPhaseKind.FULL_MOON
            phaseFrac < 0.71f -> LunarPhaseKind.WANING_GIBBOUS
            phaseFrac < 0.79f -> LunarPhaseKind.LAST_QUARTER
            else -> LunarPhaseKind.WANING_CRESCENT
        }

        val isWhiteToday = hDay in 13..15
        val isMonOrThu = todayDow == Calendar.MONDAY || todayDow == Calendar.THURSDAY

        val highlights = buildList {
            if (isWhiteToday) {
                add("اليوم من الأيام البيض المباركة (١٣، ١٤، ١٥) — يستحب صيامها")
            } else if (hDay < 13) {
                val diff = 13 - hDay
                add("الأيام البيض تبدأ بعد $diff ${if (diff == 1) "يوم" else "أيام"} (١٣، ١٤، ١٥ ${hijriMonthsArabic[hMonthIdx]})")
            } else {
                add("الأيام البيض القادمة في ١٣، ١٤، ١٥ من الشهر الهجري القادم")
            }

            if (isMonOrThu) {
                add("اليوم سنة نبوية للصيام (الإثنين والخميس تُعرض فيها الأعمال)")
            } else {
                add("صيام الإثنين والخميس سنةٌ ثابتة أسبوعياً")
            }

            seasonalHighlight(hMonthIdx, hDay)?.let { add(it) }
        }

        // Use the actual lunar month length (29 or 30 days), anchored on today's weekday.
        val daysInMonth = runCatching {
            IslamicCalendar().apply { timeInMillis = nowMillis }
                .getActualMaximum(IslamicCalendar.DAY_OF_MONTH)
                .coerceIn(29, 30)
        }.getOrDefault(30)
        val monthGrid = (1..daysInMonth).map { d ->
            val offsetDays = d - hDay
            val dayDow = (((todayDow - 1 + offsetDays) % 7 + 7) % 7) + 1
            HijriDayEntry(
                hijriDay = d,
                dayOfWeekCalendar = dayDow,
                isToday = d == hDay,
                isWhiteDay = d in 13..15,
                isSunnahFastingDay = (dayDow == Calendar.MONDAY || dayDow == Calendar.THURSDAY),
                specialOccasionArabic = specialDayLabel(hMonthIdx, d)
            )
        }

        return HijriLunarSnapshot(
            hijriDay = hDay,
            hijriMonthIndex = hMonthIdx,
            hijriMonthNameArabic = hijriMonthsArabic[hMonthIdx],
            hijriYear = hYear,
            formattedHijriArabic = "$hDay ${hijriMonthsArabic[hMonthIdx]} $hYear هـ",
            phaseFraction = phaseFrac,
            illuminationPercent = illumination,
            phaseKind = phaseKind,
            isWhiteDayToday = isWhiteToday,
            isMondayOrThursday = isMonOrThu,
            upcomingVirtuousHighlights = highlights,
            monthGrid = monthGrid
        )
    }

    private fun seasonalHighlight(monthIdx: Int, day: Int): String? {
        return when (monthIdx) {
            0 -> if (day <= 10) "عاشوراء في ١٠ محرم: صيامه يكفّر السنة الماضية" else null
            7 -> "شهر شعبان: شهر تُرفع فيه الأعمال وتكثُر فيه التلاوة"
            8 -> "شهر رمضان المبارك: شهر القرآن وليلة القدر في العشر الأواخر"
            9 -> "شهر شوال: صيام ستّ من شوال يعدل صيام الدهر"
            11 -> if (day <= 10) "عشر ذي الحجة ويوم عرفة (٩ ذي الحجة): أعظم أيام العام عملاً صالحاً" else null
            else -> null
        }
    }

    private fun specialDayLabel(monthIdx: Int, day: Int): String? {
        return when {
            monthIdx == 0 && day == 10 -> "عاشوراء"
            monthIdx == 8 && day in 21..29 -> "العشر الأواخر"
            monthIdx == 11 && day == 9 -> "يوم عرفة"
            monthIdx == 11 && day == 10 -> "عيد الأضحى"
            day in 13..15 -> "أيام بيض"
            else -> null
        }
    }

    private fun extractHijriDate(nowMillis: Long): Triple<Int, Int, Int> {
        return try {
            val hijri = IslamicCalendar().apply { timeInMillis = nowMillis }
            val day = hijri.get(IslamicCalendar.DAY_OF_MONTH).coerceIn(1, 30)
            val month = hijri.get(IslamicCalendar.MONTH).coerceIn(0, 11)
            val year = hijri.get(IslamicCalendar.YEAR)
            Triple(day, month, year)
        } catch (_: Throwable) {
            val cal = Calendar.getInstance(TimeZone.getDefault()).apply { timeInMillis = nowMillis }
            val jd = julianDate(cal.get(Calendar.YEAR), cal.get(Calendar.MONTH) + 1, cal.get(Calendar.DAY_OF_MONTH))
            val l = (jd + 0.5).toLong() - 1948440 + 10632
            val n = (l - 1) / 10631
            val rem = l - 10631 * n + 354
            val j = ((10985 - rem) / 5316) * ((50 * rem) / 17719) + (rem / 5670) * ((43 * rem) / 15238)
            val adjusted = rem - ((30 - j) / 15) * ((17719 * j) / 50) - (j / 16) * ((15238 * j) / 43) + 29
            val month = (((24 * adjusted) / 709).toInt() - 1).coerceIn(0, 11)
            val day = (adjusted - (709 * (month + 1)) / 24).toInt().coerceIn(1, 30)
            val year = (30 * n + j - 30).toInt()
            Triple(day, month, year)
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
        val b = 2.0 - a + floor(a / 4.0)
        return floor(365.25 * (y + 4716)) + floor(30.6001 * (m + 1)) + day + b - 1524.5
    }
}

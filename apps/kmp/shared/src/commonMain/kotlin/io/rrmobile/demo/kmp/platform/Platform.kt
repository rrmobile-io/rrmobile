package io.rrmobile.demo.kmp.platform

import androidx.compose.material3.ColorScheme
import androidx.compose.runtime.Composable
import kotlin.math.abs
import kotlin.math.pow
import kotlin.math.roundToLong
import kotlin.time.Clock
import kotlin.time.TimeSource

/** The four targets the app is built for. */
enum class Target(val label: String) {
    Android("Android"),
    Ios("iOS"),
    Desktop("Desktop"),
    Web("Web"),
}

/** The target this build runs on. */
expect val currentTarget: Target

/** A line that says what the device runs, such as "Android 17 (API 37)" or "macOS 26.0". */
expect fun systemDescription(): String

/**
 * The wallpaper's colors, which only Android 12 and newer have (THM-02). Null everywhere else,
 * and the app's own colors are used.
 */
@Composable
expect fun dynamicColorScheme(dark: Boolean): ColorScheme?

/** True where [dynamicColorScheme] can give colors. */
expect val dynamicColorAvailable: Boolean

/**
 * Makes the system's bars follow the app's theme setting, not the device's, so their icons stay
 * readable when the app is dark and the device is light. Only Android has bars to tell.
 */
@Composable
expect fun SystemBars(dark: Boolean)

/** Writes a warning where the target keeps its logs. */
expect fun logWarning(tag: String, message: String)

private val started = TimeSource.Monotonic.markNow()

/** Milliseconds since the app started, from a clock that never goes back. */
fun uptimeMillis(): Long = started.elapsedNow().inWholeMilliseconds

/** Milliseconds since 1970, from the device's clock. */
fun epochMillis(): Long = Clock.System.now().toEpochMilliseconds()

/** The number with exactly [decimals] digits after the point, such as 1.5 as "1.50". */
fun Double.fixed(decimals: Int): String {
    if (isNaN() || isInfinite()) return toString()
    val factor = 10.0.pow(decimals)
    val scaled = (abs(this) * factor).roundToLong()
    val whole = scaled / factor.toLong()
    val sign = if (this < 0 && scaled != 0L) "-" else ""
    if (decimals == 0) return "$sign$whole"
    val fraction = (scaled % factor.toLong()).toString().padStart(decimals, '0')
    return "$sign$whole.$fraction"
}

fun Float.fixed(decimals: Int): String = toDouble().fixed(decimals)

/** A day of the calendar, in UTC. */
data class CalendarDay(val year: Int, val month: Int, val day: Int)

private val MonthNames = listOf("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")

/** The day [epochMillis] falls on, in UTC. */
fun calendarDay(epochMillis: Long): CalendarDay {
    // Days since 1970 to a civil date, after Howard Hinnant's algorithm.
    val days = Math.floorDiv(epochMillis, 86_400_000L)
    val z = days + 719_468
    val era = Math.floorDiv(z, 146_097L)
    val dayOfEra = z - era * 146_097
    val yearOfEra = (dayOfEra - dayOfEra / 1_460 + dayOfEra / 36_524 - dayOfEra / 146_096) / 365
    val dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100)
    val mp = (5 * dayOfYear + 2) / 153
    val day = (dayOfYear - (153 * mp + 2) / 5 + 1).toInt()
    val month = (if (mp < 10) mp + 3 else mp - 9).toInt()
    val year = (yearOfEra + era * 400 + if (month <= 2) 1 else 0).toInt()
    return CalendarDay(year, month, day)
}

/** A date such as "23 Dec 2026". */
fun shortDate(epochMillis: Long): String {
    val day = calendarDay(epochMillis)
    return "${day.day} ${MonthNames[day.month - 1]} ${day.year}"
}

/** A date such as "Dec 23, 2026". */
fun mediumDate(epochMillis: Long): String {
    val day = calendarDay(epochMillis)
    return "${MonthNames[day.month - 1]} ${day.day}, ${day.year}"
}

/** A date such as "2026-12-23". */
fun isoDate(epochMillis: Long): String {
    val day = calendarDay(epochMillis)
    return "${day.year}-${day.month.toString().padStart(2, '0')}-${day.day.toString().padStart(2, '0')}"
}

private object Math {
    fun floorDiv(a: Long, b: Long): Long {
        val q = a / b
        return if ((a % b != 0L) && ((a < 0) != (b < 0))) q - 1 else q
    }
}

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import kotlin.math.floor

/** The largest whole number that JSON's numbers hold exactly, and one more. */
private const val TOO_LARGE = 9_007_199_254_740_992.0

/**
 * [base] as [change] makes it with [settings], which are a map or the text of a JSON object. It never
 * throws: what goes wrong is told to [errorHandler].
 */
@RRMobileInternalApi
public fun <T> applySettings(
    settings: Any,
    base: T,
    errorHandler: ((Throwable) -> Unit)?,
    change: (SettingsReader) -> T,
): T {
    val report: (String) -> Unit = { message -> Reports.tell(errorHandler, IllegalArgumentException(message)) }
    return try {
        change(SettingsReader(settings as? Map<*, *> ?: readJson(settings as String) as Map<*, *>, "", report))
    } catch (_: Throwable) {
        report("The settings cannot be read as a JSON object, and are not used.")
        base
    }
}

/** A number without a fraction, whatever its type is. */
internal fun wholeNumber(value: Any): Long? {
    val number = (value as? Number)?.toDouble() ?: return null
    return number.takeIf { it > -TOO_LARGE && it < TOO_LARGE && it == floor(it) }?.toLong()
}

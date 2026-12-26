package io.rrmobile.android.internal

import org.json.JSONArray
import org.json.JSONObject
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
    val report = { message: String ->
        try {
            errorHandler?.invoke(IllegalArgumentException(message)) ?: Unit
        } catch (_: Throwable) {
            // An error handler that throws must not reach the app.
        }
    }
    return try {
        change(SettingsReader(settings as? Map<*, *> ?: parse(settings as String), "", report))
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

private fun parse(text: String): Map<*, *> = plain(JSONObject(text)) as Map<*, *>

private fun plain(value: Any?): Any? =
    when (value) {
        is JSONObject -> value.keys().asSequence().associateWith { plain(value.opt(it)) }
        is JSONArray -> List(value.length()) { plain(value.opt(it)) }
        else -> value.takeUnless { it == JSONObject.NULL }
    }

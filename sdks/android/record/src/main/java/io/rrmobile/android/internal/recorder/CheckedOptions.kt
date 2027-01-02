package io.rrmobile.android.internal.recorder

import io.rrmobile.android.RecordOptions
import io.rrmobile.android.Sampling

/** An option with an invalid value is reported and replaced by its default. */
internal fun checkedOptions(
    options: RecordOptions,
    report: (Throwable) -> Unit,
): RecordOptions {
    var result = options

    fun invalid(name: String) = report(IllegalArgumentException("Invalid value for $name; using the default"))
    options.checkoutEveryNth?.let {
        if (it <= 0) {
            invalid("checkoutEveryNth")
            result = result.copy { checkoutEveryNth = null }
        }
    }
    options.checkoutEveryNms?.let {
        if (it <= 0) {
            invalid("checkoutEveryNms")
            result = result.copy { checkoutEveryNms = null }
        }
    }
    if (options.inlineIconSize < 0) {
        invalid("inlineIconSize")
        result = result.copy { inlineIconSize = RecordOptions().inlineIconSize }
    }
    if (options.maxInlineIconLength < 0) {
        invalid("maxInlineIconLength")
        result = result.copy { maxInlineIconLength = RecordOptions().maxInlineIconLength }
    }
    if (options.maxDrawingLength < 0) {
        invalid("maxDrawingLength")
        result = result.copy { maxDrawingLength = RecordOptions().maxDrawingLength }
    }
    val given = options.sampling
    val defaults = Sampling()

    fun positive(
        name: String,
        value: Long,
        default: Long,
    ): Long = if (value < 0) default.also { invalid("sampling.$name") } else value
    val touchMove = given.touchMove?.let { positive("touchMove", it, defaults.touchMove ?: 50) }
    val touchMoveCallback = positive("touchMoveCallback", given.touchMoveCallback, defaults.touchMoveCallback)
    val scroll = positive("scroll", given.scroll, defaults.scroll)
    val mutation = positive("mutation", given.mutation, defaults.mutation)
    val otherTouches = touchMove != given.touchMove || touchMoveCallback != given.touchMoveCallback
    if (otherTouches || scroll != given.scroll || mutation != given.mutation) {
        result =
            result.copy {
                sampling =
                    given.copy {
                        this.touchMove = touchMove
                        this.touchMoveCallback = touchMoveCallback
                        this.scroll = scroll
                        this.mutation = mutation
                    }
            }
    }
    return result
}

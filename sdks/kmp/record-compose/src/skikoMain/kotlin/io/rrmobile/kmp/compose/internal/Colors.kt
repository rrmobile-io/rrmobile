package io.rrmobile.kmp.compose.internal

import androidx.compose.ui.geometry.Size
import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.toArgb
import kotlin.math.round

/** How far apart two edges may be and still be one, in pixels. */
internal const val NEAR = 0.75f

internal fun colorOf(
    brush: Brush,
    alpha: Float,
): String? {
    val color = (brush as? SolidColor)?.value ?: ComposeInternals.firstColor(brush) ?: return null
    return hex(color.copy(alpha = color.alpha * alpha))
}

internal fun gradientOf(
    gradient: ComposeInternals.Gradient,
    size: Size,
    alpha: Float,
    scale: Float,
): Map<String, Any?>? {
    val colors = gradient.colors
    if (colors.size < 2 || size.width <= 0f || size.height <= 0f) return null
    val stops = ArrayList<Map<String, Any?>>()
    for ((index, color) in colors.withIndex()) {
        val offset = gradient.stops?.getOrNull(index) ?: (index.toFloat() / (colors.size - 1))
        stops.add(linkedMapOf("offset" to number(offset), "color" to hex(color.copy(alpha = color.alpha * alpha))))
    }

    fun fraction(
        value: Float,
        extent: Float,
        whenEndless: Float,
    ): Double = if (value.isInfinite() || value.isNaN()) whenEndless.toDouble() else number(value / extent)
    val map = LinkedHashMap<String, Any?>()
    if (gradient.linear) {
        map["type"] = "linear"
        map["stops"] = stops
        map["from"] = listOf(fraction(gradient.from.x, size.width, 1f), fraction(gradient.from.y, size.height, 1f))
        map["to"] = listOf(fraction(gradient.to.x, size.width, 1f), fraction(gradient.to.y, size.height, 1f))
    } else {
        map["type"] = "radial"
        map["stops"] = stops
        val centered = gradient.from.isSpecified
        map["center"] =
            listOf(
                if (centered) fraction(gradient.from.x, size.width, 0.5f) else 0.5,
                if (centered) fraction(gradient.from.y, size.height, 0.5f) else 0.5,
            )
        val radius =
            if (gradient.radius.isInfinite() ||
                gradient.radius.isNaN()
            ) {
                minOf(size.width, size.height) / 2
            } else {
                gradient.radius
            }
        map["radius"] = number(radius / scale)
    }
    return map
}

internal fun over(
    top: Color,
    under: Color,
): Color {
    val alpha = top.alpha + under.alpha * (1 - top.alpha)
    if (alpha <= 0f) return Color.Transparent

    fun mix(
        a: Float,
        b: Float,
    ) = (a * top.alpha + b * under.alpha * (1 - top.alpha)) / alpha
    return Color(mix(top.red, under.red), mix(top.green, under.green), mix(top.blue, under.blue), alpha)
}

internal fun number(value: Float): Double = round(value.toDouble() * 100) / 100

/** `#rrggbb`, or `#rrggbbaa` for a color that is partly transparent, in lower case. */
internal fun hex(color: Color): String {
    val argb = color.toArgb()
    val rgb = (argb and 0xffffff).toString(16).padStart(6, '0')
    val alpha = (argb ushr 24) and 0xff
    return if (alpha == 0xff) "#$rgb" else "#" + rgb + alpha.toString(16).padStart(2, '0')
}

package io.rrmobile.android.compose.internal.style

import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.IntSize
import io.rrmobile.android.compose.internal.round3
import io.rrmobile.android.compose.internal.toPoints
import io.rrmobile.android.internal.Reflection

/**
 * Reads brushes: the gradients that boxes and texts are filled with, and the one color of any
 * other brush. Compose keeps what a brush was given in private fields of its classes.
 */
internal class BrushReader(
    private val density: Float,
    private val reflection: Reflection,
) {
    /** Reads a brush into the background of [style]. False when it paints nothing this reader can record. */
    fun background(
        brush: Any,
        alpha: Float,
        size: IntSize,
        style: LayerStyle,
    ): Boolean {
        when (brush.javaClass.name) {
            SOLID_COLOR -> {
                val color = (reflection.get(brush, "value") as? Long)?.let { Color(it.toULong()) } ?: return false
                style.backgroundColor = hex(color, alpha) ?: return false
            }

            LINEAR_GRADIENT, RADIAL_GRADIENT -> {
                val box = Size(size.width.toFloat(), size.height.toFloat())
                style.backgroundGradient = gradient(brush, alpha, box, size) ?: return false
            }

            else -> {
                // A sweep gradient, or any other brush with a list of colors: its first color.
                @Suppress("UNCHECKED_CAST")
                val first = (reflection.get(brush, "colors") as? List<Color>)?.firstOrNull() ?: return false
                style.backgroundColor = hex(first, alpha) ?: return false
            }
        }
        return true
    }

    /**
     * A linear or radial gradient brush as the format writes it. [painted] is the area, in pixels,
     * the brush was spread over, and [box] the wireframe's box: positions are fractions of the
     * box, and lie outside 0 to 1 where the brush was spread over more than the box. Null for
     * any other brush.
     */
    fun gradient(
        brush: Any,
        alpha: Float,
        painted: Size,
        box: IntSize,
    ): Map<String, Any?>? {
        // Compose puts an end left at infinity at the far edge of what is painted, and a center
        // left unspecified in its middle.
        fun x(
            value: Float,
            unspecified: Float,
        ) = fraction(resolve(value, painted.width, unspecified), box.width, unspecified)

        fun y(
            value: Float,
            unspecified: Float,
        ) = fraction(resolve(value, painted.height, unspecified), box.height, unspecified)
        return when (brush.javaClass.name) {
            LINEAR_GRADIENT -> {
                val stops = stops(brush, alpha) ?: return null
                val start = reflection.get(brush, "start") as? Long ?: return null
                val end = reflection.get(brush, "end") as? Long ?: return null
                linkedMapOf(
                    "type" to "linear",
                    "stops" to stops,
                    "from" to listOf(x(Packed.x(start), 0f), y(Packed.y(start), 0f)),
                    "to" to listOf(x(Packed.x(end), 1f), y(Packed.y(end), 1f)),
                )
            }

            RADIAL_GRADIENT -> {
                val stops = stops(brush, alpha) ?: return null
                val center = reflection.get(brush, "center") as? Long ?: return null
                val radius = reflection.get(brush, "radius") as? Float ?: Float.POSITIVE_INFINITY
                // Compose's default radius reaches the nearer edge of what is painted.
                val pixels = if (radius.isInfinite() || radius.isNaN()) minOf(painted.width, painted.height) / 2f else radius
                linkedMapOf(
                    "type" to "radial",
                    "stops" to stops,
                    "center" to listOf(x(Packed.x(center), 0.5f), y(Packed.y(center), 0.5f)),
                    "radius" to toPoints(pixels, density),
                )
            }

            else -> {
                null
            }
        }
    }

    /** The first color of a brush with a list of colors, such as a gradient. */
    fun firstColor(
        brush: Any,
        alpha: Float,
    ): String? {
        @Suppress("UNCHECKED_CAST")
        val first = (reflection.get(brush, "colors") as? List<Color>)?.firstOrNull() ?: return null
        return hex(first, alpha)
    }

    /** The one color a border with [brush] is recorded in: its color, or the first of its colors. */
    fun color(brush: Any): Color? =
        when (brush.javaClass.name) {
            SOLID_COLOR -> {
                (reflection.get(brush, "value") as? Long)?.let { Color(it.toULong()) }
            }

            else -> {
                @Suppress("UNCHECKED_CAST")
                (reflection.get(brush, "colors") as? List<Color>)?.firstOrNull()
            }
        }

    /** A position in pixels: [unspecified] of [extent] for one left unspecified, [extent] for infinity. */
    private fun resolve(
        pixels: Float,
        extent: Float,
        unspecified: Float,
    ): Float =
        when {
            pixels.isNaN() -> unspecified * extent
            pixels == Float.POSITIVE_INFINITY -> extent
            pixels == Float.NEGATIVE_INFINITY -> 0f
            else -> pixels
        }

    private fun stops(
        brush: Any,
        alpha: Float,
    ): List<Map<String, Any?>>? {
        @Suppress("UNCHECKED_CAST")
        val colors = reflection.get(brush, "colors") as? List<Color> ?: return null
        if (colors.size < 2) return null
        @Suppress("UNCHECKED_CAST")
        val offsets = reflection.get(brush, "stops") as? List<Float>
        return colors.mapIndexed { index, color ->
            val offset = offsets?.getOrNull(index) ?: (index.toFloat() / (colors.size - 1))
            linkedMapOf("offset" to round3(offset), "color" to (hex(color, alpha, keepTransparent = true) ?: "#00000000"))
        }
    }

    /** A position in pixels as a fraction of [extent]. Compose uses infinity for "the far edge" and NaN for "not given". */
    private fun fraction(
        pixels: Float,
        extent: Int,
        whenUnspecified: Float,
    ): Float =
        when {
            pixels.isNaN() -> whenUnspecified
            pixels.isInfinite() -> if (pixels > 0) 1f else 0f
            extent <= 0 -> whenUnspecified
            else -> round3(pixels / extent)
        }

    private companion object {
        const val SOLID_COLOR = "androidx.compose.ui.graphics.SolidColor"
        const val LINEAR_GRADIENT = "androidx.compose.ui.graphics.LinearGradient"
        const val RADIAL_GRADIENT = "androidx.compose.ui.graphics.RadialGradient"
    }
}

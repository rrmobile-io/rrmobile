package io.rrmobile.android.internal.text

import android.graphics.Color
import android.graphics.Paint
import android.os.Build
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.round2
import io.rrmobile.android.internal.toPoints

/** Turns what a paint says about its letters into the style of a text or of a span (feature spec 007, rules 16 and 17). */
internal class LetterStyle(
    private val density: Float,
) {
    /**
     * Writes the color, the size and the font of letters drawn with [paint] into [style]. Black,
     * the default size, the regular weight and `sans-serif` are the format's defaults and are left out.
     */
    fun font(
        paint: Paint,
        color: Int,
        size: Float,
        style: MutableMap<String, Any?>,
    ) {
        if (color != Color.BLACK) style["color"] = PathData.hex(color)
        points(size).takeIf { it != DEFAULT_FONT_SIZE }?.let { style["fontSize"] = it }
        weight(paint).takeIf { it != 400 }?.let { style["fontWeight"] = it }
        if (italic(paint)) style["fontStyle"] = "italic"
        // The format's default family is sans-serif, so only the other three are written.
        SystemTypefaces.family(paint.typeface)?.takeIf { it != "sans-serif" }?.let { style["fontFamily"] = it }
    }

    /** The space between letters, which a paint has in ems of the text size, in points. */
    fun spacing(
        ems: Float,
        size: Float,
    ): Float = round2(ems * size / density)

    /** A shadow behind the letters, as the format has it. */
    fun shadow(
        radius: Float,
        dx: Float,
        dy: Float,
        color: Int,
    ): Map<String, Any?> {
        val shadow = linkedMapOf<String, Any?>("color" to PathData.hex(color))
        points(dx).takeIf { it != 0f }?.let { shadow["offsetX"] = it }
        points(dy).takeIf { it != 0f }?.let { shadow["offsetY"] = it }
        // Android blurs a radius r with a standard deviation of 0.57735 r + 0.5 pixels. The
        // format's blur is twice the standard deviation, as CSS has it.
        shadow["blur"] = points(2f * (BLUR_DEVIATION * radius + 0.5f))
        return shadow
    }

    /**
     * The small capitals a paint draws small letters as, and with `c2sc` capital letters too: a
     * feature of the font, which the paint's font feature settings turn on.
     */
    fun variant(paint: Paint): String? {
        val features = paint.fontFeatureSettings ?: return null
        if (!on(features, "smcp")) return null
        return if (on(features, "c2sc")) "all-small-caps" else "small-caps"
    }

    /** True when [features] names [tag] and does not turn it off, as `'smcp' 0` and `'smcp' off` do. */
    private fun on(
        features: String,
        tag: String,
    ): Boolean {
        val at = features.indexOf(tag)
        if (at < 0) return false
        val after = features.substring(at + tag.length).trimStart('\'', '"', ' ', '=')
        return !after.startsWith("0") && !after.startsWith("off")
    }

    fun weight(paint: Paint): Int {
        val typeface = paint.typeface
        val weight =
            when {
                typeface == null -> 400
                Build.VERSION.SDK_INT >= 28 -> typeface.weight
                typeface.isBold -> 700
                else -> 400
            }
        // A font with no bold of its own is made bold by drawing it thicker.
        return if (paint.isFakeBoldText && weight < 600) 700 else weight
    }

    /** A font with no italic of its own is slanted by the paint. */
    fun italic(paint: Paint): Boolean = paint.typeface?.isItalic == true || paint.textSkewX < 0f

    fun decoration(paint: Paint): String? = decoration(paint.isUnderlineText, paint.isStrikeThruText)

    fun decoration(
        underline: Boolean,
        strike: Boolean,
    ): String? =
        when {
            underline && strike -> "underline line-through"
            underline -> "underline"
            strike -> "line-through"
            else -> null
        }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)

    private companion object {
        const val DEFAULT_FONT_SIZE = 14f
        const val BLUR_DEVIATION = 0.57735f
    }
}

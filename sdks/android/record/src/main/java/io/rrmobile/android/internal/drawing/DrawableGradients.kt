package io.rrmobile.android.internal.drawing

import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.round3
import io.rrmobile.android.internal.toPoints

/** The gradients of shape drawables, from what the drawable says about itself. */
internal object DrawableGradients {
    private val P00 = listOf(0f, 0f)
    private val P01 = listOf(0f, 1f)
    private val P10 = listOf(1f, 0f)
    private val P11 = listOf(1f, 1f)

    /**
     * The gradient a shape drawable is filled with, from what the drawable says about itself
     * (rule 11), which every Android version gives. False for a fill it cannot give.
     */
    fun gradient(
        drawable: GradientDrawable,
        density: Float,
        width: Float,
        height: Float,
        style: MutableMap<String, Any?>,
    ): Boolean {
        val colors = drawable.colors ?: return false
        if (colors.isEmpty()) return false
        val alpha = drawable.alpha / 255f

        fun hex(color: Int): String = PathData.hex(color, Math.round(Color.alpha(color) * alpha).coerceIn(0, 255))
        val type = drawable.gradientType
        // A gradient of any other kind, such as one that sweeps around a point, is its first color.
        if (colors.size < 2 || (type != GradientDrawable.LINEAR_GRADIENT && type != GradientDrawable.RADIAL_GRADIENT)) {
            style["backgroundColor"] = hex(colors[0])
            return true
        }
        val stops = ArrayList<Map<String, Any?>>(colors.size)
        for ((index, color) in colors.withIndex()) {
            // Android keeps the places of the colors to itself. They are spread evenly, except
            // the middle one of three, which a layout puts at the gradient's center.
            var offset = index.toFloat() / (colors.size - 1)
            if (colors.size == 3 &&
                index == 1
            ) {
                offset = if (drawable.gradientCenterX != 0.5f) drawable.gradientCenterX else drawable.gradientCenterY
            }
            stops.add(linkedMapOf("offset" to round3(offset), "color" to hex(color)))
        }
        style["backgroundGradient"] =
            if (type == GradientDrawable.RADIAL_GRADIENT) {
                linkedMapOf(
                    "type" to "radial",
                    "stops" to stops,
                    "center" to listOf(round3(drawable.gradientCenterX), round3(drawable.gradientCenterY)),
                    "radius" to toPoints(drawable.gradientRadius, density),
                )
            } else {
                val o = drawable.orientation
                // Where Android starts and ends the gradient for each direction, as fractions of the box.
                val from: List<Float>
                val to: List<Float>
                if (o == GradientDrawable.Orientation.TOP_BOTTOM) {
                    from = P00
                    to = P01
                } else if (o == GradientDrawable.Orientation.TR_BL) {
                    from = P10
                    to = P01
                } else if (o == GradientDrawable.Orientation.RIGHT_LEFT) {
                    from = P10
                    to = P00
                } else if (o == GradientDrawable.Orientation.BR_TL) {
                    from = P11
                    to = P00
                } else if (o == GradientDrawable.Orientation.BOTTOM_TOP) {
                    from = P01
                    to = P00
                } else if (o == GradientDrawable.Orientation.BL_TR) {
                    from = P01
                    to = P10
                } else if (o == GradientDrawable.Orientation.LEFT_RIGHT) {
                    from = P00
                    to = P10
                } else {
                    from = P00
                    to = P11
                }
                linkedMapOf("type" to "linear", "stops" to stops, "from" to from, "to" to to)
            }
        return true
    }
}

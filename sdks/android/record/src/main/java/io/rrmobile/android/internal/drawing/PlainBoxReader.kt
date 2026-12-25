package io.rrmobile.android.internal.drawing

import android.graphics.drawable.Drawable
import android.graphics.drawable.GradientDrawable
import io.rrmobile.android.internal.DrawnShape
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.toPoints

/** Tells a drawable that drew one plain box, whose style it then is (feature spec 007, rule 11), from any other drawing. */
internal class PlainBoxReader(
    private val density: Float,
) {
    /**
     * The style of a drawable that drew one plain box (rule 11): one rectangle, rounded rectangle
     * or oval that fills its bounds, with at most one outline along the same edge. Null for any
     * other drawing.
     */
    fun box(
        drawable: Drawable,
        shapes: List<DrawnShape>,
        width: Float,
        height: Float,
    ): MutableMap<String, Any?>? {
        if (shapes.isEmpty() || shapes.size > 2) return null
        val gradient = drawable as? GradientDrawable
        // A shape drawable with a radius for each corner draws a path. It says itself which shape that is.
        val corners = if (gradient != null && gradient.shape == GradientDrawable.RECTANGLE) cornersOf(gradient) else null
        var fill: DrawnShape? = null
        var stroke: DrawnShape? = null
        for (shape in shapes) {
            if (shape.clipped) return null
            if (shape.kind == DrawnShape.OTHER || (shape.kind == DrawnShape.PATH && corners == null)) return null
            if (shape.fills && !shape.strokes) {
                if (fill != null || stroke != null) return null
                fill = shape
            } else if (shape.strokes && !shape.fills) {
                if (stroke != null) return null
                stroke = shape
            } else {
                return null
            }
        }
        val strokeWidth = stroke?.strokeWidth ?: 0f
        val half = strokeWidth / 2f
        // The fill reaches the edge of the bounds, or the middle of the outline. The outline's outer edge is the edge of the bounds.
        if (fill != null && !fits(fill, width, height, 0f, half)) return null
        if (stroke != null && !fits(stroke, width, height, half, half)) return null
        if (fill != null && stroke != null && kind(fill) != kind(stroke)) return null

        val style = LinkedHashMap<String, Any?>()
        if (fill != null) {
            if (fill.shader) {
                // A shape drawable says itself which colors its shader has. Any other drawable's
                // shader is read where Android lets it be (rules 11 and 43).
                if (gradient != null) {
                    if (!DrawableGradients.gradient(gradient, density, width, height, style)) return null
                } else {
                    val read = fill.gradient ?: return null
                    val format = read.format(0f, 0f, width, height, density)
                    if (format != null) style["backgroundGradient"] = format else style["backgroundColor"] = PathData.hex(fill.color)
                }
            } else {
                style["backgroundColor"] = PathData.hex(fill.color)
            }
        }
        if (stroke != null) {
            // An outline has one color: a gradient's first (specs/format/wireframes.md#gradients, rule 3).
            if (stroke.shader && stroke.gradient == null) return null
            style["borderWidth"] = points(strokeWidth)
            style["borderColor"] = PathData.hex(stroke.color)
        }
        val outline = stroke ?: fill ?: return null
        val limit = minOf(width, height) / 2f
        when {
            kind(outline) == DrawnShape.OVAL -> {
                style["borderRadius"] = points(limit)
            }

            outline.kind == DrawnShape.PATH && corners != null -> {
                // The radius of the outer edge: half the outline's width beyond its middle.
                val radii = corners.map { points(minOf(if (it > 0f) it + half else 0f, limit)) }
                if (radii.any { it > 0f }) style["borderRadius"] = if (radii.all { it == radii[0] }) radii[0] else radii
            }

            outline.radius > 0f -> {
                style["borderRadius"] = points(minOf(outline.radius + (if (stroke != null) half else 0f), limit))
            }
        }
        return style
    }

    /** A path that a shape drawable says is a rounded rectangle counts as one. */
    private fun kind(shape: DrawnShape): Int =
        when (shape.kind) {
            DrawnShape.PATH, DrawnShape.RECT -> DrawnShape.ROUND_RECT
            else -> shape.kind
        }

    /** Whether [shape] lies along the edge of the bounds, between [least] and [most] pixels in. */
    private fun fits(
        shape: DrawnShape,
        width: Float,
        height: Float,
        least: Float,
        most: Float,
    ): Boolean {
        val b = shape.bounds
        return b.left >= least - EDGE && b.left <= most + EDGE &&
            b.top >= least - EDGE && b.top <= most + EDGE &&
            width - b.right >= least - EDGE && width - b.right <= most + EDGE &&
            height - b.bottom >= least - EDGE && height - b.bottom <= most + EDGE
    }

    /** The four corner radii of a shape drawable that has one for each corner, in pixels. Null when it has one for all. */
    private fun cornersOf(drawable: GradientDrawable): FloatArray? {
        val radii =
            try {
                drawable.cornerRadii
            } catch (_: Throwable) {
                // Some Android versions throw here when the drawable has no such radii.
                null
            } ?: return null
        if (radii.size < 8) return null
        return floatArrayOf(radii[0], radii[2], radii[4], radii[6])
    }

    private fun points(pixels: Float): Float = toPoints(pixels, density)

    private companion object {
        /** How far apart, in pixels, two edges may be and still count as the same. */
        const val EDGE = 0.75f
    }
}

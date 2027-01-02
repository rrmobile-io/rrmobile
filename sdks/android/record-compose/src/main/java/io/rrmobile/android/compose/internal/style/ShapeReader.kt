package io.rrmobile.android.compose.internal.style

import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathSegment
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.unit.IntSize
import io.rrmobile.android.compose.internal.toPoints
import kotlin.math.abs

/**
 * A shape that is a rectangle or a rounded rectangle, in a box of [size]: its corner radius,
 * and the part of the box it covers, in pixels, when that is not the whole box.
 */
internal class Corners(
    val radius: Any?,
    val part: Rect?,
)

/** Reads the shapes that a box is painted in or cut off at. [density] is how many pixels a point has. */
internal class ShapeReader(
    private val density: Float,
) {
    /**
     * Reads [shape] as a rectangle or a rounded rectangle. A shape whose outline is a path counts
     * when the path is one, as with a `GenericShape` that adds a rounded rectangle. Null for any
     * other shape, which is recorded as a plain rectangle.
     */
    fun corners(
        shape: Any?,
        size: IntSize,
        node: LayoutInfo,
    ): Corners? {
        if (shape !is Shape || shape === RectangleShape) return null
        val outline =
            try {
                shape.createOutline(Size(size.width.toFloat(), size.height.toFloat()), node.layoutDirection, node.density)
            } catch (_: Throwable) {
                return null
            }
        val rect: Rect
        val radii: FloatArray
        when (outline) {
            is Outline.Rectangle -> {
                rect = outline.rect
                radii = FloatArray(4)
            }

            is Outline.Rounded -> {
                val rounded = outline.roundRect
                rect = Rect(rounded.left, rounded.top, rounded.right, rounded.bottom)
                radii =
                    floatArrayOf(
                        rounded.topLeftCornerRadius.x,
                        rounded.topRightCornerRadius.x,
                        rounded.bottomRightCornerRadius.x,
                        rounded.bottomLeftCornerRadius.x,
                    )
            }

            is Outline.Generic -> {
                val read = roundedRect(outline.path) ?: return null
                rect = read.first
                radii = read.second
            }
        }
        // A shape can reach past its box, as the clip of a scrolling view does: only what it
        // leaves of the box counts.
        val shown = rect.intersect(Rect(0f, 0f, size.width.toFloat(), size.height.toFloat()))
        if (shown.width <= 0f || shown.height <= 0f) return null
        val whole = shown.left < EDGE && shown.top < EDGE && shown.right > size.width - EDGE && shown.bottom > size.height - EDGE
        val part = if (whole) null else shown
        return Corners(radiusOf(radii.map { toPoints(it, density) }), part)
    }

    /** One number for corners that are all alike, a list of the four for others, and nothing for square ones. */
    private fun radiusOf(corners: List<Float>): Any? =
        when {
            corners.all { it == 0f } -> null
            corners.all { it == corners[0] } -> corners[0]
            else -> corners
        }

    /**
     * The rectangle and the corner radii (top left, top right, bottom right, bottom left) of a
     * path that is a rectangle or a rounded rectangle: one outline whose straight parts run along
     * the edges of its bounds and whose curves each stay in one corner. Null for any other path.
     */
    private fun roundedRect(path: Path): Pair<Rect, FloatArray>? {
        val bounds = path.getBounds()
        if (bounds.width <= 0f || bounds.height <= 0f) return null
        val centerX = bounds.center.x
        val centerY = bounds.center.y
        val radii = FloatArray(4)
        var moves = 0
        for (segment in path) {
            val p = segment.points
            when (segment.type) {
                PathSegment.Type.Move -> {
                    if (++moves > 1) return null
                }

                PathSegment.Type.Line -> {
                    val vertical =
                        Math.abs(p[2] - p[0]) < EDGE && (Math.abs(p[0] - bounds.left) < EDGE || Math.abs(p[0] - bounds.right) < EDGE)
                    val horizontal =
                        Math.abs(p[3] - p[1]) < EDGE && (Math.abs(p[1] - bounds.top) < EDGE || Math.abs(p[1] - bounds.bottom) < EDGE)
                    if (!vertical && !horizontal) return null
                }

                PathSegment.Type.Quadratic, PathSegment.Type.Conic, PathSegment.Type.Cubic -> {
                    val count = if (segment.type == PathSegment.Type.Cubic) 4 else 3
                    val left = (p[0] + p[2 * count - 2]) / 2f < centerX
                    val top = (p[1] + p[2 * count - 1]) / 2f < centerY
                    val corner = if (top) (if (left) 0 else 1) else (if (left) 3 else 2)
                    for (i in 0 until count) {
                        val x = p[2 * i]
                        val y = p[2 * i + 1]
                        if (if (left) x > centerX + EDGE else x < centerX - EDGE) return null
                        if (if (top) y > centerY + EDGE else y < centerY - EDGE) return null
                        radii[corner] = maxOf(radii[corner], if (left) x - bounds.left else bounds.right - x)
                    }
                }

                else -> {}
            }
        }
        return if (moves == 1) bounds to radii else null
    }

    private companion object {
        /** How far apart, in pixels, two edges may be and still count as the same. */
        const val EDGE = 0.75f
    }
}

package io.rrmobile.kmp.compose.internal.drawing

import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathIterator
import androidx.compose.ui.graphics.PathSegment
import kotlin.math.abs

/** How far a point may be from an edge and still lie on it, in pixels. */
private const val EDGE = 0.5f

/**
 * The rectangle and the corner radii (top left, top right, bottom right, bottom left) of a
 * path that is a rectangle or a rounded rectangle: one outline whose straight parts run along
 * the edges of its bounds and whose curves each stay in one corner. `null` for any other path.
 */
internal fun roundedRect(path: Path): Pair<Rect, FloatArray>? {
    val bounds = path.getBounds()
    if (!(bounds.width > 0f && bounds.height > 0f)) return null
    val centerX = bounds.center.x
    val centerY = bounds.center.y
    val radii = FloatArray(4)
    val p = FloatArray(8)
    var moves = 0
    val iterator = path.iterator(PathIterator.ConicEvaluation.AsQuadratics)
    while (iterator.hasNext()) {
        val type = iterator.next(p)
        when (type) {
            PathSegment.Type.Move -> {
                if (++moves > 1) return null
            }

            PathSegment.Type.Line -> {
                val vertical = abs(p[2] - p[0]) < EDGE && (abs(p[0] - bounds.left) < EDGE || abs(p[0] - bounds.right) < EDGE)
                val horizontal = abs(p[3] - p[1]) < EDGE && (abs(p[1] - bounds.top) < EDGE || abs(p[1] - bounds.bottom) < EDGE)
                if (!vertical && !horizontal) return null
            }

            PathSegment.Type.Quadratic, PathSegment.Type.Conic, PathSegment.Type.Cubic -> {
                val count = if (type == PathSegment.Type.Cubic) 4 else 3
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

            PathSegment.Type.Close -> {}

            PathSegment.Type.Done -> {
                break
            }
        }
    }
    return if (moves == 1) bounds to radii else null
}

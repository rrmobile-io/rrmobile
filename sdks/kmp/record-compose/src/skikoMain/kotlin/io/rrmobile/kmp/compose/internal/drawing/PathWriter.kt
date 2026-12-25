package io.rrmobile.kmp.compose.internal.drawing

import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathIterator
import androidx.compose.ui.graphics.PathSegment

/** Writes SVG path data from points in pixels, through [matrix] where there is one, in points. */
internal class PathWriter(
    private val scale: Float,
    private val matrix: FloatArray? = null,
) {
    private val out = StringBuilder()

    fun move(
        x: Float,
        y: Float,
    ) = command('M', x, y)

    fun line(
        x: Float,
        y: Float,
    ) = command('L', x, y)

    fun quad(
        x1: Float,
        y1: Float,
        x: Float,
        y: Float,
    ) = command('Q', x1, y1, x, y)

    fun cubic(
        x1: Float,
        y1: Float,
        x2: Float,
        y2: Float,
        x: Float,
        y: Float,
    ) = command('C', x1, y1, x2, y2, x, y)

    fun close() {
        out.append('Z')
    }

    /** An arc of an ellipse along the axes, to a point. Only written where no matrix is. */
    fun arc(
        rx: Float,
        ry: Float,
        large: Boolean,
        sweep: Boolean,
        x: Float,
        y: Float,
    ) {
        out.append('A')
        number(rx * scale)
        out.append(' ')
        number(ry * scale)
        out.append(" 0").append(if (large) " 1" else " 0").append(if (sweep) " 1 " else " 0 ")
        number(x * scale)
        out.append(' ')
        number(y * scale)
    }

    fun path(path: Path) {
        val p = FloatArray(8)
        val iterator = path.iterator(PathIterator.ConicEvaluation.AsQuadratics)
        while (iterator.hasNext()) {
            when (iterator.next(p)) {
                PathSegment.Type.Move -> move(p[0], p[1])
                PathSegment.Type.Line -> line(p[2], p[3])
                PathSegment.Type.Quadratic, PathSegment.Type.Conic -> quad(p[2], p[3], p[4], p[5])
                PathSegment.Type.Cubic -> cubic(p[2], p[3], p[4], p[5], p[6], p[7])
                PathSegment.Type.Close -> close()
                PathSegment.Type.Done -> break
            }
        }
    }

    private fun command(
        letter: Char,
        vararg points: Float,
    ) {
        out.append(letter)
        var index = 0
        while (index + 1 < points.size) {
            var x = points[index]
            var y = points[index + 1]
            if (matrix != null) {
                val mapped = matrix[0] * x + matrix[2] * y + matrix[4]
                y = matrix[1] * x + matrix[3] * y + matrix[5]
                x = mapped
            }
            if (index > 0) out.append(' ')
            number(x * scale)
            out.append(' ')
            number(y * scale)
            index += 2
        }
    }

    private fun number(value: Float) {
        val rounded = if (value.isNaN() || value.isInfinite()) 0.0 else kotlin.math.round(value.toDouble() * 100) / 100
        out.append(if (rounded == rounded.toLong().toDouble()) rounded.toLong().toString() else rounded.toString())
    }

    override fun toString(): String = out.toString()
}

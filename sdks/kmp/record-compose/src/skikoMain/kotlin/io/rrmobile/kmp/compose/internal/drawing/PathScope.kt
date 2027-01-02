package io.rrmobile.kmp.compose.internal.drawing

import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.PathIterator
import androidx.compose.ui.graphics.PathSegment
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.DrawStyle
import androidx.compose.ui.graphics.drawscope.Fill
import androidx.compose.ui.graphics.drawscope.Stroke
import io.rrmobile.kmp.compose.internal.ComposeInternals
import io.rrmobile.kmp.compose.internal.hex
import io.rrmobile.kmp.compose.internal.number

/** The scope a vector picture draws on while its paths are read. */
internal class PathScope(
    inner: DrawScope,
    private val canvas: SinkCanvas,
    private val out: MutableList<Map<String, Any?>>,
    private val budget: IntArray,
) : DrawScope by inner {
    override fun drawPath(
        path: Path,
        color: Color,
        alpha: Float,
        style: DrawStyle,
        colorFilter: ColorFilter?,
        blendMode: BlendMode,
    ) = keep(path, color.copy(alpha = color.alpha * alpha), style)

    override fun drawPath(
        path: Path,
        brush: Brush,
        alpha: Float,
        style: DrawStyle,
        colorFilter: ColorFilter?,
        blendMode: BlendMode,
    ) {
        // A path filled with a gradient is recorded with the gradient's first color.
        val color = (brush as? SolidColor)?.value ?: ComposeInternals.firstColor(brush) ?: return
        keep(path, color.copy(alpha = color.alpha * alpha), style)
    }

    private fun keep(
        path: Path,
        color: Color,
        style: DrawStyle,
    ) {
        val data = svg(path)
        budget[0] -= data.length
        if (data.isEmpty() || budget[0] < 0) return
        val entry = LinkedHashMap<String, Any?>()
        entry["type"] = "path"
        entry["d"] = data
        when (style) {
            Fill -> {
                entry["fill"] = hex(color)
                if (path.fillType == PathFillType.EvenOdd) entry["fillRule"] = "evenodd"
            }

            is Stroke -> {
                if (style.width <= 0f) return
                entry["stroke"] = hex(color)
                outline(style, entry)
            }
        }
        var node: Map<String, Any?> = entry
        canvas.affine()?.let { node = group(it, null, node) }
        // What cuts the path, from the nearest clip to the farthest.
        for (index in canvas.clips.indices.reversed()) {
            val (matrix, clip) = canvas.clips[index]
            val clipData = svg(clip)
            budget[0] -= clipData.length
            if (budget[0] < 0) return
            // A clip is in the space it was set in: the path is taken back out of it.
            node =
                if (matrix ==
                    null
                ) {
                    group(null, clipData, node)
                } else {
                    group(matrix, clipData, group(inverse(matrix) ?: return, null, node))
                }
        }
        out.add(node)
    }

    /** How an outline is drawn, but for its color. */
    private fun outline(
        style: Stroke,
        entry: MutableMap<String, Any?>,
    ) {
        if (style.width != 1f) entry["strokeWidth"] = number(style.width)
        when (style.cap) {
            StrokeCap.Round -> entry["lineCap"] = "round"
            StrokeCap.Square -> entry["lineCap"] = "square"
        }
        when (style.join) {
            StrokeJoin.Round -> entry["lineJoin"] = "round"
            StrokeJoin.Bevel -> entry["lineJoin"] = "bevel"
        }
        if (style.miter != 4f) entry["miterLimit"] = number(style.miter)
    }

    private fun group(
        transform: FloatArray?,
        clip: String?,
        child: Map<String, Any?>,
    ): Map<String, Any?> {
        val group = LinkedHashMap<String, Any?>()
        group["type"] = "group"
        if (transform != null) group["transform"] = transform.map { round4(it) }
        if (clip != null) group["clip"] = clip
        group["children"] = listOf(child)
        return group
    }

    private fun inverse(m: FloatArray): FloatArray? {
        val det = m[0] * m[3] - m[1] * m[2]
        if (det == 0f) return null
        return floatArrayOf(
            m[3] / det,
            -m[1] / det,
            -m[2] / det,
            m[0] / det,
            (m[2] * m[5] - m[3] * m[4]) / det,
            (m[1] * m[4] - m[0] * m[5]) / det,
        )
    }
}

/** A path as SVG path data, with numbers rounded to two decimal places. */
private fun svg(path: Path): String {
    val out = StringBuilder()
    val points = FloatArray(8)
    val iterator = path.iterator(PathIterator.ConicEvaluation.AsQuadratics)

    fun put(vararg indexes: Int) {
        for (index in indexes) {
            val value = kotlin.math.round(points[index].toDouble() * 100) / 100
            out.append(' ')
            out.append(if (value == value.toLong().toDouble()) value.toLong().toString() else value.toString())
        }
    }
    while (iterator.hasNext()) {
        when (iterator.next(points)) {
            PathSegment.Type.Move -> {
                out.append('M')
                put(0, 1)
            }

            PathSegment.Type.Line -> {
                out.append('L')
                put(2, 3)
            }

            PathSegment.Type.Quadratic -> {
                out.append('Q')
                put(2, 3, 4, 5)
            }

            PathSegment.Type.Conic -> {
                out.append('Q')
                put(2, 3, 4, 5)
            }

            PathSegment.Type.Cubic -> {
                out.append('C')
                put(2, 3, 4, 5, 6, 7)
            }

            PathSegment.Type.Close -> {
                out.append('Z')
            }

            PathSegment.Type.Done -> {
                break
            }
        }
    }
    return out.toString()
}

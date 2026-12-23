package io.rrmobile.kmp.compose.internal

import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.ClipOp
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Matrix
import androidx.compose.ui.graphics.Paint
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.PathSegment
import androidx.compose.ui.graphics.PathIterator
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.PointMode
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.Vertices
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.DrawStyle
import androidx.compose.ui.graphics.drawscope.Fill
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection

/** One filled shape that a node's drawing code drew behind its content, in the node's own pixels. */
internal class FilledShape(
    val brush: Brush,
    val alpha: Float,
    val bounds: Rect,
    /** The corner radius of a rounded rectangle, 0 for a rectangle, and `null` for any other path. */
    val radius: Float?,
    /** The width of the line when the shape is an outline, and `null` when it is filled. */
    val stroke: Float?,
    /** True when it was drawn after the node's content, and so over it. */
    val afterContent: Boolean,
)

/**
 * Runs a node's drawing code into a canvas that draws nothing, and keeps what it filled
 * (feature spec 013, rule 12). No pixel is made or read.
 */
internal object DrawRecorder {
    /**
     * The rectangles, rounded rectangles, circles and straight lines the node drew, where nothing
     * turned or cut them. `null` when the drawing code failed, as code that draws text into the platform's own
     * canvas does.
     */
    fun shapes(node: DrawModifierNode, size: Size, density: Density, direction: LayoutDirection): List<FilledShape>? {
        val canvas = SinkCanvas()
        val out = ArrayList<FilledShape>()
        return try {
            CanvasDrawScope().draw(density, direction, canvas, size) {
                val scope = Scope(this, canvas, out)
                with(node) { scope.draw() }
            }
            out
        } catch (_: Throwable) {
            null
        }
    }

    private class Scope(
        inner: DrawScope,
        private val canvas: SinkCanvas,
        private val out: MutableList<FilledShape>,
    ) : ContentDrawScope, DrawScope by inner {
        private var contentDrawn = false

        override fun drawContent() {
            contentDrawn = true
        }

        private fun keep(brush: Brush, alpha: Float, style: DrawStyle, topLeft: Offset, size: Size, radius: Float?) {
            if (!canvas.plain) return
            val stroke = when (style) {
                Fill -> null
                is Stroke -> if (style.pathEffect == null) style.width else return
            }
            val left = topLeft.x + canvas.dx
            val top = topLeft.y + canvas.dy
            out.add(FilledShape(brush, alpha, Rect(left, top, left + size.width, top + size.height), radius, stroke, contentDrawn))
        }

        /** A straight line along an axis is the thin rectangle it covers. */
        private fun line(brush: Brush, start: Offset, end: Offset, width: Float, cap: StrokeCap, effect: PathEffect?, alpha: Float) {
            if (effect != null || width <= 0f) return
            val half = width / 2
            val reach = if (cap == StrokeCap.Butt) 0f else half
            val radius = if (cap == StrokeCap.Round) half else 0f
            if (start.y == end.y) {
                val left = minOf(start.x, end.x) - reach
                keep(brush, alpha, Fill, Offset(left, start.y - half), Size(maxOf(start.x, end.x) + reach - left, width), radius)
            } else if (start.x == end.x) {
                val top = minOf(start.y, end.y) - reach
                keep(brush, alpha, Fill, Offset(start.x - half, top), Size(width, maxOf(start.y, end.y) + reach - top), radius)
            }
        }

        override fun drawLine(color: Color, start: Offset, end: Offset, strokeWidth: Float, cap: StrokeCap, pathEffect: PathEffect?, alpha: Float, colorFilter: ColorFilter?, blendMode: BlendMode) =
            line(SolidColor(color), start, end, strokeWidth, cap, pathEffect, alpha)

        override fun drawLine(brush: Brush, start: Offset, end: Offset, strokeWidth: Float, cap: StrokeCap, pathEffect: PathEffect?, alpha: Float, colorFilter: ColorFilter?, blendMode: BlendMode) =
            line(brush, start, end, strokeWidth, cap, pathEffect, alpha)

        override fun drawCircle(color: Color, radius: Float, center: Offset, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            keep(SolidColor(color), alpha, style, Offset(center.x - radius, center.y - radius), Size(radius * 2, radius * 2), radius)

        override fun drawCircle(brush: Brush, radius: Float, center: Offset, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            keep(brush, alpha, style, Offset(center.x - radius, center.y - radius), Size(radius * 2, radius * 2), radius)

        override fun drawRect(color: Color, topLeft: Offset, size: Size, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            keep(SolidColor(color), alpha, style, topLeft, size, 0f)

        override fun drawRect(brush: Brush, topLeft: Offset, size: Size, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            keep(brush, alpha, style, topLeft, size, 0f)

        override fun drawRoundRect(color: Color, topLeft: Offset, size: Size, cornerRadius: CornerRadius, style: DrawStyle, alpha: Float, colorFilter: ColorFilter?, blendMode: BlendMode) =
            keep(SolidColor(color), alpha, style, topLeft, size, cornerRadius.x)

        override fun drawRoundRect(brush: Brush, topLeft: Offset, size: Size, cornerRadius: CornerRadius, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            keep(brush, alpha, style, topLeft, size, cornerRadius.x)
    }

    /** A canvas that draws nothing. It only follows how the drawing was moved, turned and cut. */
    private class SinkCanvas : Canvas {
        private class State(val matrix: Matrix, val clipped: Boolean, val clips: Int)

        private val saved = ArrayList<State>()
        var matrix = Matrix()
        private var clipped = false

        /** The clips that hold now, each with the matrix it was set under. */
        val clips = ArrayList<Pair<FloatArray?, Path>>()

        val dx: Float get() = matrix.values[12]
        val dy: Float get() = matrix.values[13]

        /** True while the drawing was only moved: not turned, resized or cut. */
        val plain: Boolean
            get() = !clipped && matrix.values[0] == 1f && matrix.values[5] == 1f && matrix.values[1] == 0f && matrix.values[4] == 0f

        /** `[a, b, c, d, e, f]` of the drawing's matrix, or `null` when nothing moved it. */
        fun affine(): FloatArray? {
            val v = matrix.values
            if (v[0] == 1f && v[1] == 0f && v[4] == 0f && v[5] == 1f && v[12] == 0f && v[13] == 0f) return null
            return floatArrayOf(v[0], v[1], v[4], v[5], v[12], v[13])
        }

        override fun save() {
            saved.add(State(Matrix(matrix.values.copyOf()), clipped, clips.size))
        }

        override fun restore() {
            val state = saved.removeLastOrNull() ?: return
            matrix = state.matrix
            clipped = state.clipped
            while (clips.size > state.clips) clips.removeLast()
        }

        override fun saveLayer(bounds: Rect, paint: Paint) = save()

        override fun translate(dx: Float, dy: Float) = matrix.translate(dx, dy)

        override fun scale(sx: Float, sy: Float) = matrix.scale(sx, sy)

        override fun rotate(degrees: Float) = matrix.rotateZ(degrees)

        override fun skew(sx: Float, sy: Float) {
            concat(Matrix().apply { values[4] = sx; values[1] = sy })
        }

        override fun concat(matrix: Matrix) {
            // What is drawn goes through the new matrix first, then through the one that held.
            val next = Matrix(matrix.values.copyOf())
            next *= this.matrix
            this.matrix = next
        }

        override fun clipRect(left: Float, top: Float, right: Float, bottom: Float, clipOp: ClipOp) {
            clipped = true
            clips.add(affine() to Path().apply { addRect(Rect(left, top, right, bottom)) })
        }

        override fun clipPath(path: Path, clipOp: ClipOp) {
            clipped = true
            clips.add(affine() to path)
        }

        override fun drawLine(p1: Offset, p2: Offset, paint: Paint) {}

        override fun drawRect(left: Float, top: Float, right: Float, bottom: Float, paint: Paint) {}

        override fun drawRoundRect(left: Float, top: Float, right: Float, bottom: Float, radiusX: Float, radiusY: Float, paint: Paint) {}

        override fun drawOval(left: Float, top: Float, right: Float, bottom: Float, paint: Paint) {}

        override fun drawCircle(center: Offset, radius: Float, paint: Paint) {}

        override fun drawArc(left: Float, top: Float, right: Float, bottom: Float, startAngle: Float, sweepAngle: Float, useCenter: Boolean, paint: Paint) {}

        override fun drawPath(path: Path, paint: Paint) {}

        override fun drawImage(image: ImageBitmap, topLeftOffset: Offset, paint: Paint) {}

        override fun drawImageRect(image: ImageBitmap, srcOffset: IntOffset, srcSize: IntSize, dstOffset: IntOffset, dstSize: IntSize, paint: Paint) {}

        override fun drawPoints(pointMode: PointMode, points: List<Offset>, paint: Paint) {}

        override fun drawRawPoints(pointMode: PointMode, points: FloatArray, paint: Paint) {}

        override fun drawVertices(vertices: Vertices, blendMode: BlendMode, paint: Paint) {}

        override fun enableZ() {}

        override fun disableZ() {}
    }

    // ---- Pictures drawn from paths ----

    /**
     * The paths a vector picture draws, as the format's groups and paths, in the picture's own
     * space. `null` when the picture cannot be read or is larger than the format allows.
     */
    fun paths(vector: ComposeInternals.Vector, density: Density, direction: LayoutDirection): List<Map<String, Any?>>? {
        val canvas = SinkCanvas()
        val out = ArrayList<Map<String, Any?>>()
        val budget = IntArray(1) { MAX_PATH_DATA }
        return try {
            CanvasDrawScope().draw(density, direction, canvas, Size(vector.width, vector.height)) {
                ComposeInternals.drawVector(vector, PathScope(this, canvas, out, budget))
            }
            if (budget[0] < 0) null else out
        } catch (_: Throwable) {
            null
        }
    }

    private class PathScope(
        inner: DrawScope,
        private val canvas: SinkCanvas,
        private val out: MutableList<Map<String, Any?>>,
        private val budget: IntArray,
    ) : DrawScope by inner {
        override fun drawPath(path: Path, color: Color, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            keep(path, color.copy(alpha = color.alpha * alpha), style)

        override fun drawPath(path: Path, brush: Brush, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) {
            // A path filled with a gradient is recorded with the gradient's first color.
            val color = (brush as? SolidColor)?.value ?: ComposeInternals.firstColor(brush) ?: return
            keep(path, color.copy(alpha = color.alpha * alpha), style)
        }

        private fun keep(path: Path, color: Color, style: DrawStyle) {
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
                    if (style.width != 1f) entry["strokeWidth"] = round2(style.width)
                    when (style.cap) {
                        StrokeCap.Round -> entry["lineCap"] = "round"
                        StrokeCap.Square -> entry["lineCap"] = "square"
                    }
                    when (style.join) {
                        StrokeJoin.Round -> entry["lineJoin"] = "round"
                        StrokeJoin.Bevel -> entry["lineJoin"] = "bevel"
                    }
                    if (style.miter != 4f) entry["miterLimit"] = round2(style.miter)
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
                node = if (matrix == null) group(null, clipData, node) else group(matrix, clipData, group(inverse(matrix) ?: return, null, node))
            }
            out.add(node)
        }

        private fun group(transform: FloatArray?, clip: String?, child: Map<String, Any?>): Map<String, Any?> {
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
                m[3] / det, -m[1] / det, -m[2] / det, m[0] / det,
                (m[2] * m[5] - m[3] * m[4]) / det, (m[1] * m[4] - m[0] * m[5]) / det,
            )
        }
    }

    /** The format's limit for the path data of one drawing. */
    private const val MAX_PATH_DATA = 10_000

    private fun round2(value: Float): Double = kotlin.math.round(value.toDouble() * 100) / 100

    private fun round4(value: Float): Double = kotlin.math.round(value.toDouble() * 10000) / 10000

    private fun hex(color: Color): String {
        val argb = color.toArgb()
        val rgb = (argb and 0xffffff).toString(16).padStart(6, '0')
        val alpha = (argb ushr 24) and 0xff
        return if (alpha == 0xff) "#$rgb" else "#" + rgb + alpha.toString(16).padStart(2, '0')
    }

    /** A path as SVG path data, with numbers rounded to two decimal places. */
    fun svg(path: Path): String {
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
                PathSegment.Type.Move -> { out.append('M'); put(0, 1) }
                PathSegment.Type.Line -> { out.append('L'); put(2, 3) }
                PathSegment.Type.Quadratic -> { out.append('Q'); put(2, 3, 4, 5) }
                PathSegment.Type.Conic -> { out.append('Q'); put(2, 3, 4, 5) }
                PathSegment.Type.Cubic -> { out.append('C'); put(2, 3, 4, 5, 6, 7) }
                PathSegment.Type.Close -> out.append('Z')
                PathSegment.Type.Done -> break
            }
        }
        return out.toString()
    }
}

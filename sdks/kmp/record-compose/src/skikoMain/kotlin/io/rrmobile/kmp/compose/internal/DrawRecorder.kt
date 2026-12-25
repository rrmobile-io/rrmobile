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
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Matrix
import androidx.compose.ui.graphics.Paint
import androidx.compose.ui.graphics.PaintingStyle
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.PathIterator
import androidx.compose.ui.graphics.PathSegment
import androidx.compose.ui.graphics.PointMode
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.Vertices
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.DrawStyle
import androidx.compose.ui.graphics.drawscope.Fill
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin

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
    /** The four radii of a rounded rectangle whose corners differ: top left, top right, bottom right, bottom left. */
    val radii: FloatArray? = null,
)

/**
 * What one piece of drawing code drew (specs/format/wireframes.md, "Drawings"): the drawing
 * behind the node's content and the one over it, each `null` when nothing was drawn there.
 * [leftOut] is true when it drew something that is not recorded: a bitmap, a text, a brush with
 * no color to read, or more path data than a drawing may hold.
 */
internal class Drawn(
    val behind: Map<String, Any?>?,
    val over: Map<String, Any?>?,
    val leftOut: Boolean,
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
    fun shapes(
        node: DrawModifierNode,
        size: Size,
        density: Density,
        direction: LayoutDirection,
        anyShapeIsItsBox: Boolean = false,
    ): List<FilledShape>? {
        val canvas = SinkCanvas()
        val out = ArrayList<FilledShape>()
        return try {
            CanvasDrawScope().draw(density, direction, canvas, size) {
                val scope = Scope(this, canvas, out, anyShapeIsItsBox)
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
        /** True for a background: a shape that is no rounded rectangle is recorded as the rectangle around it. */
        private val anyShapeIsItsBox: Boolean,
    ) : ContentDrawScope,
        DrawScope by inner {
        private var contentDrawn = false

        override fun drawContent() {
            contentDrawn = true
        }

        private fun keep(
            brush: Brush,
            alpha: Float,
            style: DrawStyle,
            topLeft: Offset,
            size: Size,
            radius: Float?,
        ) {
            if (!canvas.plain) return
            val stroke =
                when (style) {
                    Fill -> null
                    is Stroke -> if (style.pathEffect == null) style.width else return
                }
            val left = topLeft.x + canvas.dx
            val top = topLeft.y + canvas.dy
            out.add(FilledShape(brush, alpha, Rect(left, top, left + size.width, top + size.height), radius, stroke, contentDrawn))
        }

        /**
         * A path that is a rectangle or a rounded rectangle, as a shape whose corners differ is
         * drawn (specs/platforms/android.md, "Boxes of one view", rule 13). Any other path is
         * left out, but for a background, which is then the rectangle around its shape.
         */
        private fun path(
            path: Path,
            brush: Brush,
            alpha: Float,
            style: DrawStyle,
        ) {
            if (!canvas.plain) return
            val stroke =
                when (style) {
                    Fill -> null
                    is Stroke -> if (style.pathEffect == null) style.width else return
                }
            val rounded = roundedRect(path)
            val bounds: Rect
            var radii: FloatArray? = null
            if (rounded != null) {
                bounds = rounded.first
                radii = rounded.second
            } else if (anyShapeIsItsBox && stroke == null) {
                bounds = path.getBounds()
                if (bounds.width <= 0f || bounds.height <= 0f) return
            } else {
                return
            }
            val same = radii == null || radii.all { it == radii[0] }
            val moved = Rect(bounds.left + canvas.dx, bounds.top + canvas.dy, bounds.right + canvas.dx, bounds.bottom + canvas.dy)
            out.add(
                FilledShape(
                    brush,
                    alpha,
                    moved,
                    if (same) radii?.get(0) ?: 0f else 0f,
                    stroke,
                    contentDrawn,
                    if (same) null else radii,
                ),
            )
        }

        override fun drawPath(
            path: Path,
            color: Color,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = path(path, SolidColor(color), alpha, style)

        override fun drawPath(
            path: Path,
            brush: Brush,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = path(path, brush, alpha, style)

        /** A straight line along an axis is the thin rectangle it covers. */
        private fun line(
            brush: Brush,
            start: Offset,
            end: Offset,
            width: Float,
            cap: StrokeCap,
            effect: PathEffect?,
            alpha: Float,
        ) {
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

        override fun drawLine(
            color: Color,
            start: Offset,
            end: Offset,
            strokeWidth: Float,
            cap: StrokeCap,
            pathEffect: PathEffect?,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = line(SolidColor(color), start, end, strokeWidth, cap, pathEffect, alpha)

        override fun drawLine(
            brush: Brush,
            start: Offset,
            end: Offset,
            strokeWidth: Float,
            cap: StrokeCap,
            pathEffect: PathEffect?,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = line(brush, start, end, strokeWidth, cap, pathEffect, alpha)

        override fun drawCircle(
            color: Color,
            radius: Float,
            center: Offset,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = keep(SolidColor(color), alpha, style, Offset(center.x - radius, center.y - radius), Size(radius * 2, radius * 2), radius)

        override fun drawCircle(
            brush: Brush,
            radius: Float,
            center: Offset,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = keep(brush, alpha, style, Offset(center.x - radius, center.y - radius), Size(radius * 2, radius * 2), radius)

        override fun drawRect(
            color: Color,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = keep(SolidColor(color), alpha, style, topLeft, size, 0f)

        override fun drawRect(
            brush: Brush,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = keep(brush, alpha, style, topLeft, size, 0f)

        override fun drawRoundRect(
            color: Color,
            topLeft: Offset,
            size: Size,
            cornerRadius: CornerRadius,
            style: DrawStyle,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = keep(SolidColor(color), alpha, style, topLeft, size, cornerRadius.x)

        override fun drawRoundRect(
            brush: Brush,
            topLeft: Offset,
            size: Size,
            cornerRadius: CornerRadius,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = keep(brush, alpha, style, topLeft, size, cornerRadius.x)
    }

    /** A canvas that draws nothing. It only follows how the drawing was moved, turned and cut. */
    private class SinkCanvas : Canvas {
        private class State(
            val matrix: Matrix,
            val clipped: Boolean,
            val clips: Int,
        )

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

        override fun saveLayer(
            bounds: Rect,
            paint: Paint,
        ) = save()

        override fun translate(
            dx: Float,
            dy: Float,
        ) = matrix.translate(dx, dy)

        override fun scale(
            sx: Float,
            sy: Float,
        ) = matrix.scale(sx, sy)

        override fun rotate(degrees: Float) = matrix.rotateZ(degrees)

        override fun skew(
            sx: Float,
            sy: Float,
        ) {
            concat(
                Matrix().apply {
                    values[4] = sx
                    values[1] = sy
                },
            )
        }

        override fun concat(matrix: Matrix) {
            // What is drawn goes through the new matrix first, then through the one that held.
            val next = Matrix(matrix.values.copyOf())
            next *= this.matrix
            this.matrix = next
        }

        override fun clipRect(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            clipOp: ClipOp,
        ) {
            clipped = true
            clips.add(affine() to Path().apply { addRect(Rect(left, top, right, bottom)) })
        }

        override fun clipPath(
            path: Path,
            clipOp: ClipOp,
        ) {
            clipped = true
            clips.add(affine() to path)
        }

        override fun drawLine(
            p1: Offset,
            p2: Offset,
            paint: Paint,
        ) {}

        override fun drawRect(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            paint: Paint,
        ) {}

        override fun drawRoundRect(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            radiusX: Float,
            radiusY: Float,
            paint: Paint,
        ) {}

        override fun drawOval(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            paint: Paint,
        ) {}

        override fun drawCircle(
            center: Offset,
            radius: Float,
            paint: Paint,
        ) {}

        override fun drawArc(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            startAngle: Float,
            sweepAngle: Float,
            useCenter: Boolean,
            paint: Paint,
        ) {}

        override fun drawPath(
            path: Path,
            paint: Paint,
        ) {}

        override fun drawImage(
            image: ImageBitmap,
            topLeftOffset: Offset,
            paint: Paint,
        ) {}

        override fun drawImageRect(
            image: ImageBitmap,
            srcOffset: IntOffset,
            srcSize: IntSize,
            dstOffset: IntOffset,
            dstSize: IntSize,
            paint: Paint,
        ) {}

        override fun drawPoints(
            pointMode: PointMode,
            points: List<Offset>,
            paint: Paint,
        ) {}

        override fun drawRawPoints(
            pointMode: PointMode,
            points: FloatArray,
            paint: Paint,
        ) {}

        override fun drawVertices(
            vertices: Vertices,
            blendMode: BlendMode,
            paint: Paint,
        ) {}

        override fun enableZ() {}

        override fun disableZ() {}
    }

    // ---- Shapes ----

    /**
     * The rectangle and the corner radii (top left, top right, bottom right, bottom left) of a
     * path that is a rectangle or a rounded rectangle: one outline whose straight parts run along
     * the edges of its bounds and whose curves each stay in one corner. `null` for any other path.
     */
    fun roundedRect(path: Path): Pair<Rect, FloatArray>? {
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

    /** How far a point may be from an edge and still lie on it, in pixels. */
    private const val EDGE = 0.5f

    // ---- Drawings made in code ----

    /**
     * What [node] draws in a box of [size] pixels, as drawings in points (feature spec 013, rule
     * 12; specs/platforms/android.md, "Images and placeholders", rules 4 and 5). The drawing code
     * runs into a canvas that writes down each call and draws nothing. `null` for a box with no size.
     *
     * Drawing code that takes the platform's own canvas, as code that draws a text does, cannot
     * run here: it stops at that call. What it drew before is kept, and the result says that
     * something was left out.
     */
    fun drawing(
        node: DrawModifierNode,
        size: Size,
        density: Density,
        direction: LayoutDirection,
    ): Drawn? {
        if (!(size.width > 0f && size.height > 0f) || !(density.density > 0f)) return null
        val canvas = DrawingCanvas(1f / density.density)
        try {
            CanvasDrawScope().draw(density, direction, canvas, size) {
                val scope = DrawingScope(this, canvas)
                with(node) { scope.draw() }
            }
        } catch (_: Throwable) {
            canvas.leftOut = true
        }
        return canvas.result(size)
    }

    /** How a shape is painted: filled, or drawn as a line of [width] pixels. A [color] of `null` could not be read. */
    private class Pen(
        val color: Color?,
        val fills: Boolean,
        val width: Float = 0f,
        val cap: StrokeCap = StrokeCap.Butt,
        val join: StrokeJoin = StrokeJoin.Miter,
        val miter: Float = 4f,
    ) {
        companion object {
            fun of(
                color: Color?,
                alpha: Float,
                style: DrawStyle,
            ): Pen {
                val faded = color?.let { it.copy(alpha = it.alpha * alpha) }
                return when (style) {
                    Fill -> Pen(faded, true)
                    is Stroke -> Pen(faded, false, style.width, style.cap, style.join, style.miter)
                }
            }

            /** A paint of a canvas the drawing code took itself. A shader's colors cannot be read back. */
            fun of(paint: Paint): Pen {
                val color = if (paint.shader != null) null else paint.color
                return if (paint.style == PaintingStyle.Stroke) {
                    Pen(color, false, paint.strokeWidth, paint.strokeCap, paint.strokeJoin, paint.strokeMiterLimit)
                } else {
                    Pen(color, true)
                }
            }
        }
    }

    /** Writes SVG path data from points in pixels, through [matrix] where there is one, in points. */
    private class PathWriter(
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

    /**
     * The canvas the drawing code of a node runs into. It draws nothing: it follows how the
     * drawing was moved, turned, resized and cut, and writes each shape down as a path of the
     * format, in points. A group holds the paths drawn under the same clips and transform.
     */
    private class DrawingCanvas(
        private val scale: Float,
    ) : Canvas {
        private class State(
            val matrix: Matrix,
            val clips: List<String>,
            val alpha: Float,
        )

        private val saved = ArrayList<State>()
        private var matrix = Matrix()
        private var clips: List<String> = emptyList()

        /** How see-through the layers around a shape make it. */
        private var alpha = 1f

        private val behind = ArrayList<Map<String, Any?>>()
        private val over = ArrayList<Map<String, Any?>>()
        private var target: MutableList<Map<String, Any?>> = behind
        private var characters = 0
        var leftOut = false

        /** The clips and the transform of the last path, and the group it went into. */
        private var lastKey: String? = null
        private var lastList: MutableList<Map<String, Any?>>? = null

        /** From here on the drawing is over the node's content. */
        fun content() {
            target = over
            lastKey = null
        }

        fun result(size: Size): Drawn {
            if (characters > MAX_PATH_DATA) return Drawn(null, null, leftOut = true)

            fun drawing(list: List<Map<String, Any?>>): Map<String, Any?>? =
                if (list.isEmpty()) {
                    null
                } else {
                    linkedMapOf(
                        "width" to round2(size.width * scale),
                        "height" to round2(size.height * scale),
                        "children" to list,
                    )
                }
            return Drawn(drawing(behind), drawing(over), leftOut)
        }

        // Transforms, clips and layers.

        override fun save() {
            saved.add(State(Matrix(matrix.values.copyOf()), clips, alpha))
        }

        override fun restore() {
            val state = saved.removeLastOrNull() ?: return
            matrix = state.matrix
            clips = state.clips
            alpha = state.alpha
        }

        override fun saveLayer(
            bounds: Rect,
            paint: Paint,
        ) {
            save()
            alpha *= paint.alpha
        }

        override fun translate(
            dx: Float,
            dy: Float,
        ) = matrix.translate(dx, dy)

        override fun scale(
            sx: Float,
            sy: Float,
        ) = matrix.scale(sx, sy)

        override fun rotate(degrees: Float) = matrix.rotateZ(degrees)

        override fun skew(
            sx: Float,
            sy: Float,
        ) {
            concat(
                Matrix().apply {
                    values[4] = sx
                    values[1] = sy
                },
            )
        }

        override fun concat(matrix: Matrix) {
            // What is drawn goes through the new matrix first, then through the one that held.
            val next = Matrix(matrix.values.copyOf())
            next *= this.matrix
            this.matrix = next
        }

        private fun affine(): FloatArray {
            val v = matrix.values
            return floatArrayOf(v[0], v[1], v[4], v[5], v[12], v[13])
        }

        /** A clip is written in the drawing's own space: through the transform in force. A clip that cuts a shape out cuts nothing off here. */
        override fun clipRect(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            clipOp: ClipOp,
        ) {
            if (clipOp != ClipOp.Intersect) return
            val writer = PathWriter(scale, affine())
            writer.move(left, top)
            writer.line(right, top)
            writer.line(right, bottom)
            writer.line(left, bottom)
            writer.close()
            clip(writer.toString())
        }

        override fun clipPath(
            path: Path,
            clipOp: ClipOp,
        ) {
            if (clipOp != ClipOp.Intersect) return
            val writer = PathWriter(scale, affine())
            writer.path(path)
            clip(writer.toString())
        }

        private fun clip(data: String) {
            clips = clips + data
            lastKey = null
        }

        // Shapes.

        fun rect(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            pen: Pen,
        ) = shape(pen) {
            move(left, top)
            line(right, top)
            line(right, bottom)
            line(left, bottom)
            close()
        }

        fun roundRect(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            radiusX: Float,
            radiusY: Float,
            pen: Pen,
        ) {
            val x = minOf(radiusX, (right - left) / 2f)
            val y = minOf(radiusY, (bottom - top) / 2f)
            if (!(x > 0f && y > 0f)) return rect(left, top, right, bottom, pen)
            shape(pen) {
                move(left + x, top)
                line(right - x, top)
                arc(x, y, large = false, sweep = true, right, top + y)
                line(right, bottom - y)
                arc(x, y, large = false, sweep = true, right - x, bottom)
                line(left + x, bottom)
                arc(x, y, large = false, sweep = true, left, bottom - y)
                line(left, top + y)
                arc(x, y, large = false, sweep = true, left + x, top)
                close()
            }
        }

        fun oval(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            pen: Pen,
        ) {
            val rx = (right - left) / 2f
            val ry = (bottom - top) / 2f
            if (!(rx > 0f && ry > 0f)) return
            val cy = top + ry
            shape(pen) {
                move(left, cy)
                arc(rx, ry, large = true, sweep = false, right, cy)
                arc(rx, ry, large = true, sweep = false, left, cy)
                close()
            }
        }

        fun arc(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            startAngle: Float,
            sweepAngle: Float,
            useCenter: Boolean,
            pen: Pen,
        ) {
            val rx = (right - left) / 2f
            val ry = (bottom - top) / 2f
            if (!(rx > 0f && ry > 0f) || sweepAngle == 0f) return
            if (abs(sweepAngle) >= 360f) return oval(left, top, right, bottom, pen)
            val cx = left + rx
            val cy = top + ry
            val start = startAngle * PI / 180
            val end = (startAngle + sweepAngle) * PI / 180
            val sx = cx + rx * cos(start).toFloat()
            val sy = cy + ry * sin(start).toFloat()
            val ex = cx + rx * cos(end).toFloat()
            val ey = cy + ry * sin(end).toFloat()
            shape(pen) {
                if (useCenter) {
                    move(cx, cy)
                    line(sx, sy)
                } else {
                    move(sx, sy)
                }
                arc(rx, ry, large = abs(sweepAngle) > 180f, sweep = sweepAngle > 0f, ex, ey)
                if (useCenter) close()
            }
        }

        fun line(
            start: Offset,
            end: Offset,
            pen: Pen,
        ) = shape(pen) {
            move(start.x, start.y)
            line(end.x, end.y)
        }

        fun path(
            path: Path,
            pen: Pen,
        ) {
            val writer = PathWriter(scale)
            writer.path(path)
            emit(writer.toString(), pen, evenOdd = path.fillType == PathFillType.EvenOdd)
        }

        /** Points as dots, or as the lines between them. [pen] is a line's: its width is a dot's size. */
        fun points(
            mode: PointMode,
            points: List<Offset>,
            pen: Pen,
        ) {
            if (points.isEmpty()) return
            when (mode) {
                PointMode.Lines -> {
                    shape(pen) {
                        var index = 0
                        while (index + 1 < points.size) {
                            move(points[index].x, points[index].y)
                            line(points[index + 1].x, points[index + 1].y)
                            index += 2
                        }
                    }
                }

                PointMode.Polygon -> {
                    shape(pen) {
                        move(points[0].x, points[0].y)
                        for (index in 1 until points.size) line(points[index].x, points[index].y)
                    }
                }

                else -> {
                    // A dot is round with a round end, and a square with any other.
                    val half = (if (pen.width > 0f) pen.width else 1f) / 2f
                    val fill = Pen(pen.color, true)
                    for (point in points) {
                        if (pen.cap == StrokeCap.Round) {
                            oval(point.x - half, point.y - half, point.x + half, point.y + half, fill)
                        } else {
                            rect(point.x - half, point.y - half, point.x + half, point.y + half, fill)
                        }
                    }
                }
            }
        }

        private inline fun shape(
            pen: Pen,
            build: PathWriter.() -> Unit,
        ) {
            val writer = PathWriter(scale)
            writer.build()
            emit(writer.toString(), pen, evenOdd = false)
        }

        private fun emit(
            data: String,
            pen: Pen,
            evenOdd: Boolean,
        ) {
            if (data.isEmpty()) return
            val color = pen.color
            if (color == null || !color.isSpecified) {
                // A shape whose color cannot be read, as one filled with a shader the code made itself.
                leftOut = true
                return
            }
            val faded = color.copy(alpha = (color.alpha * alpha).coerceIn(0f, 1f))
            if ((faded.toArgb() ushr 24) == 0) return
            val hex = hex(faded)
            val path = LinkedHashMap<String, Any?>()
            path["type"] = "path"
            path["d"] = data
            if (pen.fills) {
                path["fill"] = hex
                if (evenOdd) path["fillRule"] = "evenodd"
            } else {
                path["stroke"] = hex
                // A width of 0 is a line one pixel wide.
                val width = round2((if (pen.width > 0f) pen.width else 1f) * scale)
                if (width != 1.0) path["strokeWidth"] = width
                when (pen.cap) {
                    StrokeCap.Round -> path["lineCap"] = "round"
                    StrokeCap.Square -> path["lineCap"] = "square"
                }
                when (pen.join) {
                    StrokeJoin.Round -> path["lineJoin"] = "round"
                    StrokeJoin.Bevel -> path["lineJoin"] = "bevel"
                    else -> if (pen.miter != 4f) path["miterLimit"] = round2(pen.miter)
                }
            }
            add(path, data.length)
        }

        private fun add(
            path: Map<String, Any?>,
            length: Int,
        ) {
            val transform = transform()
            val key = if (clips.isEmpty() && transform == null) "" else clips.joinToString("|") + "#" + (transform?.joinToString(",") ?: "")
            val same = lastList?.takeIf { key == lastKey }
            val list =
                same ?: group(transform).also {
                    lastKey = key
                    lastList = it
                }
            list.add(path)
            characters += length
        }

        /** A new group for the clips and the transform in force: each clip around the next, the transform innermost. */
        private fun group(transform: List<Double>?): MutableList<Map<String, Any?>> {
            var list = target
            for (clip in clips) {
                val children = ArrayList<Map<String, Any?>>()
                list.add(linkedMapOf("type" to "group", "clip" to clip, "children" to children))
                characters += clip.length
                list = children
            }
            if (transform != null) {
                val children = ArrayList<Map<String, Any?>>()
                list.add(linkedMapOf("type" to "group", "transform" to transform, "children" to children))
                list = children
            }
            return list
        }

        /** The transform in force, in points, as `[a, b, c, d, e, f]`. `null` when it changes nothing. */
        private fun transform(): List<Double>? {
            val v = matrix.values
            val result = listOf(round4(v[0]), round4(v[1]), round4(v[4]), round4(v[5]), round2(v[12] * scale), round2(v[13] * scale))
            return if (result == IDENTITY) null else result
        }

        // What drawing code draws on a canvas it took itself (`drawIntoCanvas`).

        override fun drawLine(
            p1: Offset,
            p2: Offset,
            paint: Paint,
        ) = line(p1, p2, linePen(paint))

        override fun drawRect(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            paint: Paint,
        ) = rect(left, top, right, bottom, Pen.of(paint))

        override fun drawRoundRect(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            radiusX: Float,
            radiusY: Float,
            paint: Paint,
        ) = roundRect(left, top, right, bottom, radiusX, radiusY, Pen.of(paint))

        override fun drawOval(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            paint: Paint,
        ) = oval(left, top, right, bottom, Pen.of(paint))

        override fun drawCircle(
            center: Offset,
            radius: Float,
            paint: Paint,
        ) = oval(center.x - radius, center.y - radius, center.x + radius, center.y + radius, Pen.of(paint))

        override fun drawArc(
            left: Float,
            top: Float,
            right: Float,
            bottom: Float,
            startAngle: Float,
            sweepAngle: Float,
            useCenter: Boolean,
            paint: Paint,
        ) = arc(left, top, right, bottom, startAngle, sweepAngle, useCenter, Pen.of(paint))

        override fun drawPath(
            path: Path,
            paint: Paint,
        ) = path(path, Pen.of(paint))

        override fun drawImage(
            image: ImageBitmap,
            topLeftOffset: Offset,
            paint: Paint,
        ) {
            leftOut = true
        }

        override fun drawImageRect(
            image: ImageBitmap,
            srcOffset: IntOffset,
            srcSize: IntSize,
            dstOffset: IntOffset,
            dstSize: IntSize,
            paint: Paint,
        ) {
            leftOut = true
        }

        override fun drawPoints(
            pointMode: PointMode,
            points: List<Offset>,
            paint: Paint,
        ) = points(pointMode, points, linePen(paint))

        override fun drawRawPoints(
            pointMode: PointMode,
            points: FloatArray,
            paint: Paint,
        ) {
            val list = ArrayList<Offset>(points.size / 2)
            var index = 0
            while (index + 1 < points.size) {
                list.add(Offset(points[index], points[index + 1]))
                index += 2
            }
            points(pointMode, list, linePen(paint))
        }

        override fun drawVertices(
            vertices: Vertices,
            blendMode: BlendMode,
            paint: Paint,
        ) {
            leftOut = true
        }

        override fun enableZ() {}

        override fun disableZ() {}

        /** A line is drawn as a line, whatever the paint says of filling. */
        private fun linePen(paint: Paint): Pen =
            Pen(
                if (paint.shader != null) null else paint.color,
                false,
                paint.strokeWidth,
                paint.strokeCap,
                paint.strokeJoin,
                paint.strokeMiterLimit,
            )

        private companion object {
            val IDENTITY = listOf(1.0, 0.0, 0.0, 1.0, 0.0, 0.0)
        }
    }

    /**
     * The scope the drawing code runs on. It hands every shape to the [DrawingCanvas] with the
     * brush it was drawn with: a gradient is recorded with its first color, which a canvas could
     * not read back. `drawContent` marks where the node's content would be.
     */
    private class DrawingScope(
        inner: DrawScope,
        private val canvas: DrawingCanvas,
    ) : ContentDrawScope,
        DrawScope by inner {
        override fun drawContent() = canvas.content()

        private fun colorOf(brush: Brush): Color? = (brush as? SolidColor)?.value ?: ComposeInternals.firstColor(brush)

        private fun linePen(
            color: Color?,
            width: Float,
            cap: StrokeCap,
            alpha: Float,
        ): Pen = Pen(color?.let { it.copy(alpha = it.alpha * alpha) }, false, width, cap)

        override fun drawLine(
            color: Color,
            start: Offset,
            end: Offset,
            strokeWidth: Float,
            cap: StrokeCap,
            pathEffect: PathEffect?,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.line(start, end, linePen(color, strokeWidth, cap, alpha))

        override fun drawLine(
            brush: Brush,
            start: Offset,
            end: Offset,
            strokeWidth: Float,
            cap: StrokeCap,
            pathEffect: PathEffect?,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.line(start, end, linePen(colorOf(brush), strokeWidth, cap, alpha))

        override fun drawRect(
            color: Color,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.rect(topLeft.x, topLeft.y, topLeft.x + size.width, topLeft.y + size.height, Pen.of(color, alpha, style))

        override fun drawRect(
            brush: Brush,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.rect(topLeft.x, topLeft.y, topLeft.x + size.width, topLeft.y + size.height, Pen.of(colorOf(brush), alpha, style))

        override fun drawRoundRect(
            color: Color,
            topLeft: Offset,
            size: Size,
            cornerRadius: CornerRadius,
            style: DrawStyle,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas
            .roundRect(
                topLeft.x,
                topLeft.y,
                topLeft.x + size.width,
                topLeft.y + size.height,
                cornerRadius.x,
                cornerRadius.y,
                Pen.of(color, alpha, style),
            )

        override fun drawRoundRect(
            brush: Brush,
            topLeft: Offset,
            size: Size,
            cornerRadius: CornerRadius,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas
            .roundRect(
                topLeft.x,
                topLeft.y,
                topLeft.x + size.width,
                topLeft.y + size.height,
                cornerRadius.x,
                cornerRadius.y,
                Pen.of(colorOf(brush), alpha, style),
            )

        override fun drawCircle(
            color: Color,
            radius: Float,
            center: Offset,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.oval(center.x - radius, center.y - radius, center.x + radius, center.y + radius, Pen.of(color, alpha, style))

        override fun drawCircle(
            brush: Brush,
            radius: Float,
            center: Offset,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.oval(center.x - radius, center.y - radius, center.x + radius, center.y + radius, Pen.of(colorOf(brush), alpha, style))

        override fun drawOval(
            color: Color,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.oval(topLeft.x, topLeft.y, topLeft.x + size.width, topLeft.y + size.height, Pen.of(color, alpha, style))

        override fun drawOval(
            brush: Brush,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.oval(topLeft.x, topLeft.y, topLeft.x + size.width, topLeft.y + size.height, Pen.of(colorOf(brush), alpha, style))

        override fun drawArc(
            color: Color,
            startAngle: Float,
            sweepAngle: Float,
            useCenter: Boolean,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas
            .arc(
                topLeft.x,
                topLeft.y,
                topLeft.x + size.width,
                topLeft.y + size.height,
                startAngle,
                sweepAngle,
                useCenter,
                Pen.of(color, alpha, style),
            )

        override fun drawArc(
            brush: Brush,
            startAngle: Float,
            sweepAngle: Float,
            useCenter: Boolean,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas
            .arc(
                topLeft.x,
                topLeft.y,
                topLeft.x + size.width,
                topLeft.y + size.height,
                startAngle,
                sweepAngle,
                useCenter,
                Pen.of(colorOf(brush), alpha, style),
            )

        override fun drawPath(
            path: Path,
            color: Color,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.path(path, Pen.of(color, alpha, style))

        override fun drawPath(
            path: Path,
            brush: Brush,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.path(path, Pen.of(colorOf(brush), alpha, style))

        override fun drawPoints(
            points: List<Offset>,
            pointMode: PointMode,
            color: Color,
            strokeWidth: Float,
            cap: StrokeCap,
            pathEffect: PathEffect?,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.points(pointMode, points, linePen(color, strokeWidth, cap, alpha))

        override fun drawPoints(
            points: List<Offset>,
            pointMode: PointMode,
            brush: Brush,
            strokeWidth: Float,
            cap: StrokeCap,
            pathEffect: PathEffect?,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = canvas.points(pointMode, points, linePen(colorOf(brush), strokeWidth, cap, alpha))

        // A bitmap is never recorded (specs/principles.md).

        override fun drawImage(
            image: ImageBitmap,
            topLeft: Offset,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) {
            canvas.leftOut = true
        }

        @Suppress("OVERRIDE_DEPRECATION")
        override fun drawImage(
            image: ImageBitmap,
            srcOffset: IntOffset,
            srcSize: IntSize,
            dstOffset: IntOffset,
            dstSize: IntSize,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) {
            canvas.leftOut = true
        }

        override fun drawImage(
            image: ImageBitmap,
            srcOffset: IntOffset,
            srcSize: IntSize,
            dstOffset: IntOffset,
            dstSize: IntSize,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
            filterQuality: FilterQuality,
        ) {
            canvas.leftOut = true
        }
    }

    // ---- Pictures drawn from paths ----

    /**
     * The paths a vector picture draws, as the format's groups and paths, in the picture's own
     * space. `null` when the picture cannot be read or is larger than the format allows.
     */
    fun paths(
        vector: ComposeInternals.Vector,
        density: Density,
        direction: LayoutDirection,
    ): List<Map<String, Any?>>? {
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
}

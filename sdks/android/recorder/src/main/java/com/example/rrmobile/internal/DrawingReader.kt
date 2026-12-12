package com.example.rrmobile.internal

import android.graphics.Bitmap
import android.graphics.Picture
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Region
import androidx.compose.ui.draw.BuildDrawCacheParams
import androidx.compose.ui.draw.CacheDrawScope
import androidx.compose.ui.draw.DrawResult
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.PathSegment
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.asComposePath
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.DrawStyle
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection

/**
 * Reads what a drawing modifier draws in code, as specs/features/003-drawings-made-in-code.md
 * describes. The modifier's drawing code runs on a canvas of our own that writes down each shape
 * instead of drawing it, and the shapes come back as drawings (specs/format/wireframes.md#drawings),
 * in points. Nothing is drawn on the screen. Main thread only.
 */
internal class DrawingReader(private val reflection: Reflection) {

    /**
     * What one drawing modifier drew: [behind] before the view's content, [over] after it. [leftOut]
     * is true when it drew something that is not recorded, such as a bitmap or a text, or more path
     * data than a drawing may hold.
     */
    class Drawn(val behind: Map<String, Any?>?, val over: Map<String, Any?>?, val leftOut: Boolean)

    /** True for a modifier whose drawing code this reader runs. */
    fun isDrawing(modifier: Any): Boolean = when (modifier.javaClass.name) {
        DRAW_BEHIND, DRAW_WITH_CONTENT, DRAW_WITH_CACHE -> true
        else -> false
    }

    /**
     * The drawing node of a library's own that [node], the node of [modifier], draws with: the node
     * itself, or a node it hands its drawing to, as Material's wavy progress indicators do. Null
     * when it draws nothing, or when the recorder reads the modifier in another way.
     */
    fun libraryDrawing(modifier: Any, node: Any?): Any? {
        if (node == null || isDrawing(modifier) || modifier.javaClass.name in READ_ELSEWHERE) return null
        return drawingNode(node, 0)
    }

    private fun drawingNode(node: Any, depth: Int): Any? {
        if (node is DrawModifierNode) return node
        if (depth > 4) return null
        // A delegating node keeps its first delegate, and each delegate the next one as its child.
        var delegate = reflection.get(node, "delegate")
        while (delegate != null) {
            drawingNode(delegate, depth + 1)?.let { return it }
            delegate = reflection.get(delegate, "child")
        }
        return null
    }

    /**
     * What [modifier] draws in a box of [size] pixels: a drawing modifier, or a drawing node from
     * [libraryDrawing]. Null when its drawing code failed.
     */
    @Suppress("UNCHECKED_CAST")
    fun read(modifier: Any, size: IntSize, density: Density, direction: LayoutDirection): Drawn? {
        if (size.width <= 0 || size.height <= 0) return null
        val area = Size(size.width.toFloat(), size.height.toFloat())
        catcher.reset(density.density, size.width, size.height)
        try {
            val code: (ContentDrawScope) -> Unit = when (modifier.javaClass.name) {
                DRAW_BEHIND -> reflection.get(modifier, "onDraw") as? (DrawScope) -> Unit ?: return null
                DRAW_WITH_CONTENT -> reflection.get(modifier, "onDraw") as? (ContentDrawScope) -> Unit ?: return null
                DRAW_WITH_CACHE -> {
                    val build = reflection.get(modifier, "onBuildDrawCache") as? (CacheDrawScope) -> DrawResult ?: return null
                    cached(build, Params(area, density, direction)) ?: return null
                }
                // A cache node is built again, as `drawWithCache` is, so that its own cache stays as it is.
                CACHE_NODE -> {
                    val build = reflection.get(modifier, "block") as? (CacheDrawScope) -> DrawResult ?: return null
                    cached(build, Params(area, density, direction)) ?: return null
                }
                else -> {
                    val node = modifier as? DrawModifierNode ?: return null
                    { scope -> with(node) { scope.draw() } }
                }
            }
            scope.draw(density, direction, canvas, area) { code(Scope(this, catcher)) }
        } catch (_: Throwable) {
            return null
        }
        return catcher.result()
    }

    /**
     * The drawing code a `drawWithCache` modifier settles on: its build block, run again on a cache
     * scope of our own. That scope cannot make graphics layers, so a build block that asks for one
     * throws, and the drawing is left out.
     */
    @Suppress("UNCHECKED_CAST")
    private fun cached(build: (CacheDrawScope) -> DrawResult, params: BuildDrawCacheParams): ((ContentDrawScope) -> Unit)? {
        val type = CacheDrawScope::class.java
        val scope = type.getDeclaredConstructor().apply { isAccessible = true }.newInstance()
        type.getDeclaredField("cacheParams").apply { isAccessible = true }.set(scope, params)
        return reflection.get(build(scope), "block") as? (ContentDrawScope) -> Unit
    }

    // One of each, used again for every drawing: making an Android canvas allocates native memory.
    private val catcher = Catcher(reflection)
    private val canvas = androidx.compose.ui.graphics.Canvas(catcher)
    private val scope = CanvasDrawScope()

    private class Params(override val size: Size, override val density: Density, override val layoutDirection: LayoutDirection) : BuildDrawCacheParams

    /**
     * The scope the drawing code runs on. It passes every call to Compose's own scope, which draws
     * on the [Catcher], except two: a gradient becomes its first color, which the canvas could not
     * read back, and `drawContent` marks where the view's content would be.
     */
    private class Scope(private val inner: DrawScope, private val catcher: Catcher) : ContentDrawScope, DrawScope by inner {
        override fun drawContent() = catcher.content()

        override fun drawLine(brush: Brush, start: Offset, end: Offset, strokeWidth: Float, cap: StrokeCap, pathEffect: PathEffect?, alpha: Float, colorFilter: ColorFilter?, blendMode: BlendMode) =
            inner.drawLine(catcher.colorOf(brush), start, end, strokeWidth, cap, pathEffect, alpha, colorFilter, blendMode)

        override fun drawRect(brush: Brush, topLeft: Offset, size: Size, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            inner.drawRect(catcher.colorOf(brush), topLeft, size, alpha, style, colorFilter, blendMode)

        override fun drawRoundRect(brush: Brush, topLeft: Offset, size: Size, cornerRadius: CornerRadius, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            inner.drawRoundRect(catcher.colorOf(brush), topLeft, size, cornerRadius, style, alpha, colorFilter, blendMode)

        override fun drawCircle(brush: Brush, radius: Float, center: Offset, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            inner.drawCircle(catcher.colorOf(brush), radius, center, alpha, style, colorFilter, blendMode)

        override fun drawOval(brush: Brush, topLeft: Offset, size: Size, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            inner.drawOval(catcher.colorOf(brush), topLeft, size, alpha, style, colorFilter, blendMode)

        override fun drawArc(brush: Brush, startAngle: Float, sweepAngle: Float, useCenter: Boolean, topLeft: Offset, size: Size, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            inner.drawArc(catcher.colorOf(brush), startAngle, sweepAngle, useCenter, topLeft, size, alpha, style, colorFilter, blendMode)

        override fun drawPath(path: Path, brush: Brush, alpha: Float, style: DrawStyle, colorFilter: ColorFilter?, blendMode: BlendMode) =
            inner.drawPath(path, catcher.colorOf(brush), alpha, style, colorFilter, blendMode)
    }

    /**
     * A canvas that draws nothing and writes down every shape it is asked to draw, with the
     * transform and clips in force, as paths in points.
     */
    private class Catcher(private val reflection: Reflection) : android.graphics.Canvas() {
        private class State(val matrix: android.graphics.Matrix, val clips: List<String>, val alpha: Float)

        private var density = 1f
        private var width = 0
        private var height = 0
        private val saved = ArrayList<State>()
        private var matrix = android.graphics.Matrix()
        private var clips: List<String> = emptyList()
        private var alpha = 1f

        private var behind = ArrayList<Map<String, Any?>>()
        private var over = ArrayList<Map<String, Any?>>()
        private var target = behind
        private var lastKey: String? = null
        private var lastList: MutableList<Map<String, Any?>>? = null
        private var characters = 0
        private var leftOut = false

        /** Starts a drawing of [width] by [height] pixels. */
        fun reset(density: Float, width: Int, height: Int) {
            this.density = density
            this.width = width
            this.height = height
            saved.clear()
            matrix = android.graphics.Matrix()
            clips = emptyList()
            alpha = 1f
            behind = ArrayList()
            over = ArrayList()
            target = behind
            lastKey = null
            lastList = null
            characters = 0
            leftOut = false
        }

        fun content() {
            target = over
            lastKey = null
        }

        /** A brush as one color: its own, or a gradient's first. */
        fun colorOf(brush: Brush): Color {
            if (brush is SolidColor) return brush.value
            @Suppress("UNCHECKED_CAST")
            val first = (reflection.get(brush, "colors") as? List<Color>)?.firstOrNull()
            if (first == null) leftOut = true
            return first ?: Color.Transparent
        }

        fun result(): Drawn {
            if (characters > VectorReader.MAX_PATH_DATA) return Drawn(null, null, leftOut = true)
            fun drawing(list: List<Map<String, Any?>>) = if (list.isEmpty()) null else linkedMapOf<String, Any?>(
                "width" to round2(width / density),
                "height" to round2(height / density),
                "children" to list,
            )
            return Drawn(drawing(behind), drawing(over), leftOut)
        }

        // ---- Transforms, clips and layers ----

        override fun save(): Int {
            saved.add(State(android.graphics.Matrix(matrix), clips, alpha))
            return saved.size
        }

        override fun saveLayer(left: Float, top: Float, right: Float, bottom: Float, paint: android.graphics.Paint?): Int {
            val count = save()
            if (paint != null) alpha *= paint.alpha / 255f
            return count
        }

        override fun saveLayer(bounds: RectF?, paint: android.graphics.Paint?): Int = saveLayer(0f, 0f, 0f, 0f, paint)

        override fun saveLayerAlpha(left: Float, top: Float, right: Float, bottom: Float, alpha: Int): Int {
            val count = save()
            this.alpha *= alpha / 255f
            return count
        }

        override fun saveLayerAlpha(bounds: RectF?, alpha: Int): Int = saveLayerAlpha(0f, 0f, 0f, 0f, alpha)

        override fun restore() {
            if (saved.isEmpty()) return
            val state = saved.removeAt(saved.size - 1)
            matrix = state.matrix
            clips = state.clips
            alpha = state.alpha
        }

        override fun getSaveCount(): Int = saved.size + 1

        override fun restoreToCount(saveCount: Int) {
            while (saved.size + 1 > saveCount && saved.isNotEmpty()) restore()
        }

        override fun translate(dx: Float, dy: Float) {
            matrix.preTranslate(dx, dy)
        }

        override fun scale(sx: Float, sy: Float) {
            matrix.preScale(sx, sy)
        }

        override fun rotate(degrees: Float) {
            matrix.preRotate(degrees)
        }

        override fun skew(sx: Float, sy: Float) {
            matrix.preSkew(sx, sy)
        }

        override fun concat(matrix: android.graphics.Matrix?) {
            if (matrix != null) this.matrix.preConcat(matrix)
        }

        override fun setMatrix(matrix: android.graphics.Matrix?) {
            this.matrix = android.graphics.Matrix(matrix ?: android.graphics.Matrix())
        }

        @Deprecated("Deprecated in Java")
        override fun getMatrix(ctm: android.graphics.Matrix) {
            ctm.set(matrix)
        }

        override fun clipRect(left: Float, top: Float, right: Float, bottom: Float): Boolean {
            val path = android.graphics.Path()
            path.addRect(left, top, right, bottom, android.graphics.Path.Direction.CW)
            clip(path)
            return true
        }

        @Deprecated("Deprecated in Java")
        override fun clipRect(left: Float, top: Float, right: Float, bottom: Float, op: Region.Op): Boolean {
            // Cutting a hole out is not recorded: everything stays.
            if (op == Region.Op.INTERSECT) clipRect(left, top, right, bottom)
            return true
        }

        override fun clipRect(rect: RectF): Boolean = clipRect(rect.left, rect.top, rect.right, rect.bottom)

        override fun clipRect(rect: Rect): Boolean = clipRect(rect.left.toFloat(), rect.top.toFloat(), rect.right.toFloat(), rect.bottom.toFloat())

        override fun clipOutRect(left: Float, top: Float, right: Float, bottom: Float): Boolean = true

        override fun clipPath(path: android.graphics.Path): Boolean {
            clip(android.graphics.Path(path))
            return true
        }

        @Deprecated("Deprecated in Java")
        override fun clipPath(path: android.graphics.Path, op: Region.Op): Boolean {
            if (op == Region.Op.INTERSECT) clipPath(path)
            return true
        }

        override fun clipOutPath(path: android.graphics.Path): Boolean = true

        override fun getClipBounds(bounds: Rect): Boolean {
            bounds.set(-BIG, -BIG, BIG, BIG)
            return true
        }

        override fun getWidth(): Int = width

        override fun getHeight(): Int = height

        /** A clip, written in the drawing's own space: through the transform in force, in points. */
        private fun clip(local: android.graphics.Path) {
            local.transform(matrix)
            clips = clips + segments(local, 1f / density)
            lastKey = null
        }

        // ---- Shapes ----

        override fun drawRect(left: Float, top: Float, right: Float, bottom: Float, paint: android.graphics.Paint) {
            shape(paint) { move(left, top); line(right, top); line(right, bottom); line(left, bottom); close() }
        }

        override fun drawRect(rect: RectF, paint: android.graphics.Paint) = drawRect(rect.left, rect.top, rect.right, rect.bottom, paint)

        override fun drawRect(rect: Rect, paint: android.graphics.Paint) = drawRect(rect.left.toFloat(), rect.top.toFloat(), rect.right.toFloat(), rect.bottom.toFloat(), paint)

        override fun drawRoundRect(left: Float, top: Float, right: Float, bottom: Float, rx: Float, ry: Float, paint: android.graphics.Paint) {
            val x = minOf(rx, (right - left) / 2f)
            val y = minOf(ry, (bottom - top) / 2f)
            if (!(x > 0f && y > 0f)) return drawRect(left, top, right, bottom, paint)
            shape(paint) {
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

        override fun drawRoundRect(rect: RectF, rx: Float, ry: Float, paint: android.graphics.Paint) = drawRoundRect(rect.left, rect.top, rect.right, rect.bottom, rx, ry, paint)

        override fun drawOval(left: Float, top: Float, right: Float, bottom: Float, paint: android.graphics.Paint) {
            val rx = (right - left) / 2f
            val ry = (bottom - top) / 2f
            if (!(rx > 0f && ry > 0f)) return
            val cy = top + ry
            shape(paint) {
                move(left, cy)
                arc(rx, ry, large = true, sweep = false, right, cy)
                arc(rx, ry, large = true, sweep = false, left, cy)
                close()
            }
        }

        override fun drawOval(oval: RectF, paint: android.graphics.Paint) = drawOval(oval.left, oval.top, oval.right, oval.bottom, paint)

        override fun drawCircle(cx: Float, cy: Float, radius: Float, paint: android.graphics.Paint) = drawOval(cx - radius, cy - radius, cx + radius, cy + radius, paint)

        override fun drawArc(left: Float, top: Float, right: Float, bottom: Float, startAngle: Float, sweepAngle: Float, useCenter: Boolean, paint: android.graphics.Paint) {
            val rx = (right - left) / 2f
            val ry = (bottom - top) / 2f
            if (!(rx > 0f && ry > 0f) || sweepAngle == 0f) return
            if (Math.abs(sweepAngle) >= 360f) return drawOval(left, top, right, bottom, paint)
            val cx = left + rx
            val cy = top + ry
            val start = Math.toRadians(startAngle.toDouble())
            val end = Math.toRadians((startAngle + sweepAngle).toDouble())
            val sx = cx + rx * Math.cos(start).toFloat()
            val sy = cy + ry * Math.sin(start).toFloat()
            val ex = cx + rx * Math.cos(end).toFloat()
            val ey = cy + ry * Math.sin(end).toFloat()
            shape(paint) {
                if (useCenter) {
                    move(cx, cy)
                    line(sx, sy)
                } else {
                    move(sx, sy)
                }
                arc(rx, ry, large = Math.abs(sweepAngle) > 180f, sweep = sweepAngle > 0f, ex, ey)
                if (useCenter) close()
            }
        }

        override fun drawArc(oval: RectF, startAngle: Float, sweepAngle: Float, useCenter: Boolean, paint: android.graphics.Paint) =
            drawArc(oval.left, oval.top, oval.right, oval.bottom, startAngle, sweepAngle, useCenter, paint)

        override fun drawLine(startX: Float, startY: Float, stopX: Float, stopY: Float, paint: android.graphics.Paint) {
            shape(paint, line = true) { move(startX, startY); line(stopX, stopY) }
        }

        override fun drawLines(pts: FloatArray, offset: Int, count: Int, paint: android.graphics.Paint) {
            if (count < 4) return
            shape(paint, line = true) {
                var i = offset
                while (i + 3 < offset + count) {
                    move(pts[i], pts[i + 1])
                    line(pts[i + 2], pts[i + 3])
                    i += 4
                }
            }
        }

        override fun drawLines(pts: FloatArray, paint: android.graphics.Paint) = drawLines(pts, 0, pts.size, paint)

        override fun drawPath(path: android.graphics.Path, paint: android.graphics.Paint) {
            val type = path.fillType
            if (type == android.graphics.Path.FillType.INVERSE_WINDING || type == android.graphics.Path.FillType.INVERSE_EVEN_ODD) {
                leftOut = true
                return
            }
            val d = segments(path, 1f / density)
            if (d.isEmpty()) return
            emit(d, paint, line = false, evenOdd = type == android.graphics.Path.FillType.EVEN_ODD)
        }

        override fun drawPaint(paint: android.graphics.Paint) = fillAll(paint)

        override fun drawColor(color: Int) = fillAll(android.graphics.Paint().apply { this.color = color })

        override fun drawARGB(a: Int, r: Int, g: Int, b: Int) = drawColor(android.graphics.Color.argb(a, r, g, b))

        override fun drawRGB(r: Int, g: Int, b: Int) = drawColor(android.graphics.Color.rgb(r, g, b))

        /** Paint that covers the whole drawing. */
        private fun fillAll(paint: android.graphics.Paint) {
            val kept = matrix
            matrix = android.graphics.Matrix()
            drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint.apply { style = android.graphics.Paint.Style.FILL })
            matrix = kept
        }

        // ---- What is not recorded: pixels and text ----

        override fun drawBitmap(bitmap: Bitmap, left: Float, top: Float, paint: android.graphics.Paint?) { leftOut = true }

        override fun drawBitmap(bitmap: Bitmap, src: Rect?, dst: RectF, paint: android.graphics.Paint?) { leftOut = true }

        override fun drawBitmap(bitmap: Bitmap, src: Rect?, dst: Rect, paint: android.graphics.Paint?) { leftOut = true }

        override fun drawBitmap(bitmap: Bitmap, matrix: android.graphics.Matrix, paint: android.graphics.Paint?) { leftOut = true }

        override fun drawBitmapMesh(bitmap: Bitmap, meshWidth: Int, meshHeight: Int, verts: FloatArray, vertOffset: Int, colors: IntArray?, colorOffset: Int, paint: android.graphics.Paint?) { leftOut = true }

        override fun drawPicture(picture: Picture) { leftOut = true }

        override fun drawPicture(picture: Picture, dst: RectF) { leftOut = true }

        override fun drawPicture(picture: Picture, dst: Rect) { leftOut = true }

        override fun drawPoint(x: Float, y: Float, paint: android.graphics.Paint) { leftOut = true }

        override fun drawPoints(pts: FloatArray?, offset: Int, count: Int, paint: android.graphics.Paint) { leftOut = true }

        override fun drawPoints(pts: FloatArray, paint: android.graphics.Paint) { leftOut = true }

        override fun drawVertices(mode: android.graphics.Canvas.VertexMode, vertexCount: Int, verts: FloatArray, vertOffset: Int, texs: FloatArray?, texOffset: Int, colors: IntArray?, colorOffset: Int, indices: ShortArray?, indexOffset: Int, indexCount: Int, paint: android.graphics.Paint) { leftOut = true }

        override fun drawText(text: CharArray, index: Int, count: Int, x: Float, y: Float, paint: android.graphics.Paint) = wroteText()

        override fun drawText(text: String, x: Float, y: Float, paint: android.graphics.Paint) = wroteText()

        override fun drawText(text: String, start: Int, end: Int, x: Float, y: Float, paint: android.graphics.Paint) = wroteText()

        override fun drawText(text: CharSequence, start: Int, end: Int, x: Float, y: Float, paint: android.graphics.Paint) = wroteText()

        override fun drawTextOnPath(text: CharArray, index: Int, count: Int, path: android.graphics.Path, hOffset: Float, vOffset: Float, paint: android.graphics.Paint) = wroteText()

        override fun drawTextOnPath(text: String, path: android.graphics.Path, hOffset: Float, vOffset: Float, paint: android.graphics.Paint) = wroteText()

        override fun drawTextRun(text: CharArray, index: Int, count: Int, contextIndex: Int, contextCount: Int, x: Float, y: Float, isRtl: Boolean, paint: android.graphics.Paint) = wroteText()

        override fun drawTextRun(text: CharSequence, start: Int, end: Int, contextStart: Int, contextEnd: Int, x: Float, y: Float, isRtl: Boolean, paint: android.graphics.Paint) = wroteText()

        private fun wroteText() {
            leftOut = true
        }

        // ---- Writing shapes ----

        /** Writes one shape that [build] outlines in pixels, local to the transform in force. */
        private fun shape(paint: android.graphics.Paint, line: Boolean = false, build: PathWriter.() -> Unit) {
            val writer = PathWriter(1f / density)
            writer.build()
            emit(writer.toString(), paint, line, evenOdd = false)
        }

        private fun emit(d: String, paint: android.graphics.Paint, line: Boolean, evenOdd: Boolean) {
            if (paint.shader != null) {
                leftOut = true
                return
            }
            val color = paint.color
            val opacity = android.graphics.Color.alpha(color) / 255f * alpha
            val a = Math.round(opacity * 255f).coerceIn(0, 255)
            if (a == 0) return
            val hex = hex(color, a)
            val style = paint.style
            val fills = !line && style != android.graphics.Paint.Style.STROKE
            val strokes = line || style != android.graphics.Paint.Style.FILL
            val path = linkedMapOf<String, Any?>("type" to "path", "d" to d)
            if (fills) {
                path["fill"] = hex
                if (evenOdd) path["fillRule"] = "evenodd"
            }
            if (strokes) {
                path["stroke"] = hex
                // A width of 0 is a line one pixel wide.
                val width = if (paint.strokeWidth > 0f) paint.strokeWidth else 1f
                round2(width / density).takeIf { it != 1f }?.let { path["strokeWidth"] = it }
                when (paint.strokeCap) {
                    android.graphics.Paint.Cap.ROUND -> path["lineCap"] = "round"
                    android.graphics.Paint.Cap.SQUARE -> path["lineCap"] = "square"
                    else -> {}
                }
                when (paint.strokeJoin) {
                    android.graphics.Paint.Join.ROUND -> path["lineJoin"] = "round"
                    android.graphics.Paint.Join.BEVEL -> path["lineJoin"] = "bevel"
                    else -> {}
                }
                if (paint.strokeJoin == android.graphics.Paint.Join.MITER && paint.strokeMiter != 4f) path["miterLimit"] = round2(paint.strokeMiter)
            }
            add(path, d.length)
        }

        /** Puts [path] into the groups for the clips and transform in force, reusing the last ones when they are the same. */
        private fun add(path: Map<String, Any?>, length: Int) {
            val transform = transform()
            val key = if (clips.isEmpty() && transform == null) "" else clips.joinToString("|") + "#" + (transform?.joinToString(",") ?: "")
            val list = if (key == lastKey && lastList != null) {
                lastList!!
            } else {
                var into: MutableList<Map<String, Any?>> = target
                for (clip in clips) {
                    val children = ArrayList<Map<String, Any?>>()
                    into.add(linkedMapOf("type" to "group", "clip" to clip, "children" to children))
                    characters += clip.length
                    into = children
                }
                if (transform != null) {
                    val children = ArrayList<Map<String, Any?>>()
                    into.add(linkedMapOf("type" to "group", "transform" to transform, "children" to children))
                    into = children
                }
                lastKey = key
                lastList = into
                into
            }
            list.add(path)
            characters += length
        }

        /** The transform in force, in points, as `[a, b, c, d, e, f]`. Null when it changes nothing. */
        private fun transform(): List<Float>? {
            if (matrix.isIdentity) return null
            val values = FloatArray(9)
            matrix.getValues(values)
            val result = listOf(
                round4(values[android.graphics.Matrix.MSCALE_X]),
                round4(values[android.graphics.Matrix.MSKEW_Y]),
                round4(values[android.graphics.Matrix.MSKEW_X]),
                round4(values[android.graphics.Matrix.MSCALE_Y]),
                round2(values[android.graphics.Matrix.MTRANS_X] / density),
                round2(values[android.graphics.Matrix.MTRANS_Y] / density),
            )
            return if (result == IDENTITY) null else result
        }
    }

    /** Writes SVG path data from coordinates in pixels, multiplied by [scale]. */
    private class PathWriter(private val scale: Float) {
        private val out = StringBuilder()

        fun move(x: Float, y: Float) = command('M', x, y)
        fun line(x: Float, y: Float) = command('L', x, y)
        fun quad(x1: Float, y1: Float, x: Float, y: Float) = command('Q', x1, y1, x, y)
        fun cubic(x1: Float, y1: Float, x2: Float, y2: Float, x: Float, y: Float) = command('C', x1, y1, x2, y2, x, y)
        fun close() {
            out.append('Z')
        }

        fun arc(rx: Float, ry: Float, large: Boolean, sweep: Boolean, x: Float, y: Float) {
            command('A', rx, ry, 0f)
            out.append(if (large) " 1" else " 0").append(if (sweep) " 1 " else " 0 ")
            VectorReader.number(out, x * scale)
            out.append(' ')
            VectorReader.number(out, y * scale)
        }

        private fun command(letter: Char, vararg numbers: Float) {
            out.append(letter)
            numbers.forEachIndexed { index, value ->
                if (index > 0) out.append(' ')
                VectorReader.number(out, value * scale)
            }
        }

        override fun toString(): String = out.toString()
    }

    private companion object {
        const val DRAW_BEHIND = "androidx.compose.ui.draw.DrawBehindElement"
        const val DRAW_WITH_CACHE = "androidx.compose.ui.draw.DrawWithCacheElement"
        const val DRAW_WITH_CONTENT = "androidx.compose.ui.draw.DrawWithContentElement"
        const val CACHE_NODE = "androidx.compose.ui.draw.CacheDrawModifierNodeImpl"

        /** Modifiers whose drawing the recorder reads in another way: as style, a picture or a text. */
        val READ_ELSEWHERE = setOf(
            "androidx.compose.foundation.BackgroundElement",
            "androidx.compose.foundation.BorderModifierNodeElement",
            "androidx.compose.ui.draw.PainterElement",
            "androidx.compose.foundation.text.modifiers.TextStringSimpleElement",
            "androidx.compose.foundation.text.modifiers.TextAnnotatedStringElement",
            "androidx.compose.foundation.text.modifiers.SelectableTextAnnotatedStringElement",
        )
        const val BIG = 1 shl 20
        val IDENTITY = listOf(1f, 0f, 0f, 1f, 0f, 0f)

        private val DIGITS = "0123456789abcdef".toCharArray()

        /** `#rrggbb`, or `#rrggbbaa` when [alpha] is below 255. */
        fun hex(color: Int, alpha: Int): String {
            val out = CharArray(if (alpha == 255) 7 else 9)
            out[0] = '#'
            for (i in 0 until 6) out[1 + i] = DIGITS[(color shr (20 - 4 * i)) and 0xF]
            if (alpha != 255) {
                out[7] = DIGITS[(alpha shr 4) and 0xF]
                out[8] = DIGITS[alpha and 0xF]
            }
            return String(out)
        }

        /** Path data for [path], whose coordinates are in pixels, multiplied by [scale]. */
        fun segments(path: android.graphics.Path, scale: Float): String {
            val writer = PathWriter(scale)
            for (segment in path.asComposePath()) {
                val p = segment.points
                when (segment.type) {
                    PathSegment.Type.Move -> writer.move(p[0], p[1])
                    PathSegment.Type.Line -> writer.line(p[2], p[3])
                    PathSegment.Type.Quadratic -> writer.quad(p[2], p[3], p[4], p[5])
                    PathSegment.Type.Cubic -> writer.cubic(p[2], p[3], p[4], p[5], p[6], p[7])
                    PathSegment.Type.Close -> writer.close()
                    else -> {}
                }
            }
            return writer.toString()
        }

        // Adding zero turns −0 into 0.
        fun round2(value: Float): Float = Math.round(value * 100f) / 100f + 0f
        fun round4(value: Float): Float = Math.round(value * 10000f) / 10000f + 0f
    }
}

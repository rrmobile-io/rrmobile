package io.rrmobile.android.internal

import android.graphics.Bitmap
import android.graphics.BlendMode
import android.graphics.BlendModeColorFilter
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorFilter
import android.graphics.Matrix
import android.graphics.NinePatch
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Picture
import android.graphics.PorterDuff
import android.graphics.PorterDuffColorFilter
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Region
import android.os.Build
import android.text.TextPaint
import androidx.annotation.RequiresApi
import java.lang.reflect.Method

/**
 * What drawing code drew on a [RecordingCanvas]: [behind] before the view's content, [over] after
 * it, each a drawing (specs/format/wireframes.md#drawings). [leftOut] is true when it drew
 * something that is not recorded, such as a bitmap or a text, or more path data than a drawing
 * may hold.
 */
@RRMobileInternalApi
public class Drawn(
    public val behind: Map<String, Any?>?,
    public val over: Map<String, Any?>?,
    public val leftOut: Boolean,
    public val reach: Reach? = null,
    public val pathReach: Reach? = null,
)

/**
 * How far what was drawn reaches, in points of the drawing's own space, an outline's width
 * included: past the drawing's box when it reaches outside it, as React Native's `outline` does.
 * Only shapes that are neither clipped nor turned or scaled count. [Drawn.pathReach] is the same
 * without the outlines' width.
 */
@RRMobileInternalApi
public data class Reach(
    val left: Float,
    val top: Float,
    val right: Float,
    val bottom: Float,
) {
    public fun union(other: Reach): Reach =
        Reach(minOf(left, other.left), minOf(top, other.top), maxOf(right, other.right), maxOf(bottom, other.bottom))
}

/** Reads the outline of a platform path into path data. */
@RRMobileInternalApi
public interface PathSegments {
    /** Writes [path] to [writer]. False when the path cannot be read: it is then left out. */
    public fun write(
        path: Path,
        writer: PathWriter,
    ): Boolean
}

/**
 * One shape as the canvas was asked to draw it, kept beside its path data so that a reader can
 * tell a plain box (feature spec 007, rule 11). [bounds] are in pixels of the drawing's own
 * space, after the transform in force.
 */
@RRMobileInternalApi
public class DrawnShape(
    public val kind: Int,
    public val bounds: RectF,
    /** The corner radius of a rounded rectangle, in pixels. */
    public val radius: Float,
    public val fills: Boolean,
    public val strokes: Boolean,
    /**
     * The color it was drawn in, with its transparency. For a shape with a shader, the first
     * color of its [gradient], and not set when the gradient cannot be read.
     */
    public val color: Int,
    /** The width of its outline, in pixels. */
    public val strokeWidth: Float,
    /** A clip was in force. */
    public val clipped: Boolean,
    /** Filled by a shader. Unless the canvas could read its [gradient], the shape itself was left out. */
    public val shader: Boolean,
    /** The gradient of the shader, in the drawing's own space, with the shape's transparency. */
    public val gradient: PaintGradient? = null,
) {
    @RRMobileInternalApi
    public companion object {
        public const val RECT: Int = 0
        public const val ROUND_RECT: Int = 1
        public const val OVAL: Int = 2

        /** A path the canvas could not tell the shape of. Its bounds are the path's. */
        public const val PATH: Int = 3

        /** A line, an arc, or a box that the transform in force turned or skewed. */
        public const val OTHER: Int = 4
    }
}

/**
 * One run of letters as the canvas was asked to draw it, for the two texts that Material draws
 * in code (feature spec 007, rule 30). [left] and [baseline] are in pixels of the drawing's own
 * space, after the transform in force, and [scale] is how much larger that transform draws the
 * letters than [paint], a copy of the paint they were drawn with, says.
 */
@RRMobileInternalApi
public class DrawnText(
    public val text: String,
    public val left: Float,
    public val baseline: Float,
    public val scale: Float,
    public val paint: TextPaint,
    public val color: Int,
)

/**
 * A canvas that draws nothing and writes down every shape it is asked to draw, with the
 * transform and clips in force, as paths in points (feature spec 003, rule 10; feature spec 007,
 * rule 10). No bitmap is behind it, and nothing it is given is ever drawn. Main thread only.
 *
 * One canvas is used again for every drawing: making an Android canvas allocates native memory.
 */
@RRMobileInternalApi
public class RecordingCanvas(
    private val paths: PathSegments,
) : Canvas() {
    private class State(
        val matrix: Matrix,
        val clips: List<String>,
        val alpha: Float,
        val clipBox: RectF?,
    )

    init {
        // Everything this class is asked to draw it writes down itself, and its own transform
        // is the one it keeps below. What Android draws without asking, it draws on the canvas
        // underneath: a vector drawable first paints itself into a bitmap as large as it is
        // drawn there. That canvas scales everything to nothing, so no such bitmap is ever made.
        super.scale(0f, 0f)
    }

    private var density = 1f
    private var width = 0
    private var height = 0
    private val saved = ArrayList<State>()
    private var matrix = Matrix()
    private var clips: List<String> = emptyList()
    private var alpha = 1f

    private var behind = ArrayList<Map<String, Any?>>()
    private var over = ArrayList<Map<String, Any?>>()
    private var target = behind
    private var lastKey: String? = null
    private var lastList: MutableList<Map<String, Any?>>? = null
    private var characters = 0
    private var leftOut = false

    /**
     * True for the drawing code of an Android view (feature spec 007, rule 29). The canvas then
     * says what a view's canvas says about its clip, the view's own box, and records a point as
     * the dot it is. Off for a Compose drawing, which is recorded as it always was.
     */
    private var ofView = false

    /** The part of the drawing that the rectangles clipped so far leave, in its pixels. Kept for a view. */
    private var clipBox: RectF? = null
    private val inverse = Matrix()
    private val mapped = RectF()

    /** The letters this drawing was asked to draw, when asked for with [reset]. Otherwise letters are left out. */
    public var texts: ArrayList<DrawnText>? = null
        private set

    /**
     * Whether a paint's color filter is applied to the color that is recorded. A drawable gets its
     * tint as a color filter, so this is on for drawables (feature spec 007, rule 14). It is off
     * for Compose drawings, which leave a color filter out (feature spec 003).
     */
    private var tints = false

    /** The shapes of this drawing, when asked for with [reset]. */
    public var shapes: ArrayList<DrawnShape>? = null
        private set

    /** The box that the shape being written is, when it is one. */
    private var boxKind = DrawnShape.OTHER
    private val boxBounds = RectF()
    private var boxRadius = 0f
    private val values = FloatArray(9)

    /**
     * Starts a drawing of [width] by [height] pixels whose top left corner is at
     * ([originX], [originY]) of the space the drawing code draws in. With [boxes] the shapes are
     * kept as well ([shapes]), and with [texts] the letters ([RecordingCanvas.texts]). [ofView]
     * is set for the drawing code of an Android view.
     */
    public fun reset(
        density: Float,
        width: Int,
        height: Int,
        originX: Float = 0f,
        originY: Float = 0f,
        tints: Boolean = false,
        boxes: Boolean = false,
        ofView: Boolean = false,
        texts: Boolean = false,
    ) {
        this.density = density
        this.width = width
        this.height = height
        this.tints = tints
        this.ofView = ofView
        clipBox = if (ofView) RectF(0f, 0f, width.toFloat(), height.toFloat()) else null
        this.texts = if (texts) ArrayList(2) else null
        saved.clear()
        matrix = Matrix()
        if (originX != 0f || originY != 0f) matrix.setTranslate(-originX, -originY)
        clips = emptyList()
        alpha = 1f
        behind = ArrayList()
        over = ArrayList()
        target = behind
        lastKey = null
        lastList = null
        characters = 0
        leftOut = false
        shapes = if (boxes) ArrayList(2) else null
        boxKind = DrawnShape.OTHER
        reach = null
        pathReach = null
        pendingReach = null
    }

    /** How far the shapes drawn so far reach, and how far the one about to be emitted does. */
    private var reach: Reach? = null
    private var pathReach: Reach? = null
    private var pendingReach: Reach? = null

    /** From here on the drawing is over the view's content. */
    public fun content() {
        target = over
        lastKey = null
    }

    /** Notes that something was drawn that is not recorded. */
    public fun leaveOut() {
        leftOut = true
    }

    public fun result(): Drawn {
        if (characters > PathData.MAX) return Drawn(null, null, leftOut = true)

        fun drawing(list: List<Map<String, Any?>>) =
            if (list.isEmpty()) {
                null
            } else {
                linkedMapOf<String, Any?>(
                    "width" to PathData.round2(width / density),
                    "height" to PathData.round2(height / density),
                    "children" to list,
                )
            }
        return Drawn(drawing(behind), drawing(over), leftOut, reach, pathReach)
    }

    // ---- Transforms, clips and layers ----

    override fun save(): Int {
        saved.add(State(Matrix(matrix), clips, alpha, clipBox?.let(::RectF)))
        return saved.size
    }

    override fun saveLayer(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        paint: Paint?,
    ): Int {
        val count = save()
        if (paint != null) alpha *= paint.alpha / 255f
        return count
    }

    override fun saveLayer(
        bounds: RectF?,
        paint: Paint?,
    ): Int = saveLayer(0f, 0f, 0f, 0f, paint)

    override fun saveLayerAlpha(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        alpha: Int,
    ): Int {
        val count = save()
        this.alpha *= alpha / 255f
        return count
    }

    override fun saveLayerAlpha(
        bounds: RectF?,
        alpha: Int,
    ): Int = saveLayerAlpha(0f, 0f, 0f, 0f, alpha)

    // The older ways to open a layer, which views written long ago still use. Without these the
    // layer would be opened on the canvas underneath, and never closed there.

    @Deprecated("Deprecated in Java")
    override fun saveLayer(
        bounds: RectF?,
        paint: Paint?,
        saveFlags: Int,
    ): Int = saveLayer(0f, 0f, 0f, 0f, paint)

    @Deprecated("Deprecated in Java")
    override fun saveLayer(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        paint: Paint?,
        saveFlags: Int,
    ): Int = saveLayer(left, top, right, bottom, paint)

    @Deprecated("Deprecated in Java")
    override fun saveLayerAlpha(
        bounds: RectF?,
        alpha: Int,
        saveFlags: Int,
    ): Int = saveLayerAlpha(0f, 0f, 0f, 0f, alpha)

    @Deprecated("Deprecated in Java")
    override fun saveLayerAlpha(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        alpha: Int,
        saveFlags: Int,
    ): Int = saveLayerAlpha(left, top, right, bottom, alpha)

    override fun restore() {
        if (saved.isEmpty()) return
        val state = saved.removeAt(saved.size - 1)
        matrix = state.matrix
        clips = state.clips
        alpha = state.alpha
        clipBox = state.clipBox
    }

    override fun getSaveCount(): Int = saved.size + 1

    override fun restoreToCount(saveCount: Int) {
        while (saved.size + 1 > saveCount && saved.isNotEmpty()) restore()
    }

    override fun translate(
        dx: Float,
        dy: Float,
    ) {
        matrix.preTranslate(dx, dy)
    }

    override fun scale(
        sx: Float,
        sy: Float,
    ) {
        matrix.preScale(sx, sy)
    }

    override fun rotate(degrees: Float) {
        matrix.preRotate(degrees)
    }

    override fun skew(
        sx: Float,
        sy: Float,
    ) {
        matrix.preSkew(sx, sy)
    }

    override fun concat(matrix: Matrix?) {
        if (matrix != null) this.matrix.preConcat(matrix)
    }

    override fun setMatrix(matrix: Matrix?) {
        this.matrix = Matrix(matrix ?: Matrix())
    }

    @Deprecated("Deprecated in Java")
    override fun getMatrix(ctm: Matrix) {
        ctm.set(matrix)
    }

    override fun clipRect(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
    ): Boolean {
        val box = clipBox
        if (box != null && matrix.rectStaysRect()) {
            mapped.set(left, top, right, bottom)
            matrix.mapRect(mapped)
            if (!box.intersect(mapped)) box.setEmpty()
        }
        val path = Path()
        path.addRect(left, top, right, bottom, Path.Direction.CW)
        clip(path)
        return true
    }

    @Deprecated("Deprecated in Java")
    override fun clipRect(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        op: Region.Op,
    ): Boolean {
        // Cutting a hole out is not recorded: everything stays.
        if (op == Region.Op.INTERSECT) clipRect(left, top, right, bottom)
        return true
    }

    override fun clipRect(rect: RectF): Boolean = clipRect(rect.left, rect.top, rect.right, rect.bottom)

    override fun clipRect(rect: Rect): Boolean =
        clipRect(rect.left.toFloat(), rect.top.toFloat(), rect.right.toFloat(), rect.bottom.toFloat())

    override fun clipRect(
        left: Int,
        top: Int,
        right: Int,
        bottom: Int,
    ): Boolean = clipRect(left.toFloat(), top.toFloat(), right.toFloat(), bottom.toFloat())

    override fun clipOutRect(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
    ): Boolean = true

    override fun clipPath(path: Path): Boolean {
        clip(Path(path))
        return true
    }

    @Deprecated("Deprecated in Java")
    override fun clipPath(
        path: Path,
        op: Region.Op,
    ): Boolean {
        if (op == Region.Op.INTERSECT) clipPath(path)
        return true
    }

    override fun clipOutPath(path: Path): Boolean = true

    override fun getClipBounds(bounds: Rect): Boolean {
        val box = clipBox
        if (box != null && matrix.invert(inverse)) {
            // What a view's canvas says: the part of its box that is not clipped away, in the
            // space of the transform in force. Drawing code reads it to learn how much room it has.
            mapped.set(box)
            inverse.mapRect(mapped)
            mapped.roundOut(bounds)
            return !bounds.isEmpty
        }
        bounds.set(-BIG, -BIG, BIG, BIG)
        return true
    }

    // Nothing is ever outside the clip: drawing code must not skip a shape because this canvas
    // has no pixels to draw it on.

    @Suppress("DEPRECATION")
    @Deprecated("Deprecated in Java")
    override fun quickReject(
        rect: RectF,
        type: EdgeType,
    ): Boolean = false

    @Suppress("DEPRECATION")
    @Deprecated("Deprecated in Java")
    override fun quickReject(
        path: Path,
        type: EdgeType,
    ): Boolean = false

    @Suppress("DEPRECATION")
    @Deprecated("Deprecated in Java")
    override fun quickReject(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        type: EdgeType,
    ): Boolean = false

    override fun quickReject(rect: RectF): Boolean = false

    override fun quickReject(path: Path): Boolean = false

    override fun quickReject(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
    ): Boolean = false

    override fun getWidth(): Int = width

    override fun getHeight(): Int = height

    /** A clip, written in the drawing's own space: through the transform in force, in points. */
    private fun clip(local: Path) {
        local.transform(matrix)
        val writer = PathWriter(1f / density)
        if (!paths.write(local, writer)) {
            // A clip that cannot be read cuts nothing off.
            leftOut = true
            return
        }
        clips = clips + writer.toString()
        lastKey = null
    }

    // ---- Shapes ----

    override fun drawRect(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        paint: Paint,
    ) {
        box(DrawnShape.RECT, left, top, right, bottom, 0f)
        shape(paint) {
            move(left, top)
            line(right, top)
            line(right, bottom)
            line(left, bottom)
            close()
        }
    }

    override fun drawRect(
        rect: RectF,
        paint: Paint,
    ): Unit = drawRect(rect.left, rect.top, rect.right, rect.bottom, paint)

    override fun drawRect(
        rect: Rect,
        paint: Paint,
    ): Unit = drawRect(rect.left.toFloat(), rect.top.toFloat(), rect.right.toFloat(), rect.bottom.toFloat(), paint)

    override fun drawRoundRect(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        rx: Float,
        ry: Float,
        paint: Paint,
    ) {
        val x = minOf(rx, (right - left) / 2f)
        val y = minOf(ry, (bottom - top) / 2f)
        if (!(x > 0f && y > 0f)) return drawRect(left, top, right, bottom, paint)
        // Corners that are not round are no plain box.
        if (Math.abs(x - y) < 0.01f) box(DrawnShape.ROUND_RECT, left, top, right, bottom, x)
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

    override fun drawRoundRect(
        rect: RectF,
        rx: Float,
        ry: Float,
        paint: Paint,
    ): Unit = drawRoundRect(rect.left, rect.top, rect.right, rect.bottom, rx, ry, paint)

    override fun drawOval(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        paint: Paint,
    ) {
        val rx = (right - left) / 2f
        val ry = (bottom - top) / 2f
        if (!(rx > 0f && ry > 0f)) return
        val cy = top + ry
        box(DrawnShape.OVAL, left, top, right, bottom, minOf(rx, ry))
        shape(paint) {
            move(left, cy)
            arc(rx, ry, large = true, sweep = false, right, cy)
            arc(rx, ry, large = true, sweep = false, left, cy)
            close()
        }
    }

    override fun drawOval(
        oval: RectF,
        paint: Paint,
    ): Unit = drawOval(oval.left, oval.top, oval.right, oval.bottom, paint)

    override fun drawCircle(
        cx: Float,
        cy: Float,
        radius: Float,
        paint: Paint,
    ): Unit = drawOval(cx - radius, cy - radius, cx + radius, cy + radius, paint)

    override fun drawArc(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        startAngle: Float,
        sweepAngle: Float,
        useCenter: Boolean,
        paint: Paint,
    ) {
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

    override fun drawArc(
        oval: RectF,
        startAngle: Float,
        sweepAngle: Float,
        useCenter: Boolean,
        paint: Paint,
    ): Unit = drawArc(oval.left, oval.top, oval.right, oval.bottom, startAngle, sweepAngle, useCenter, paint)

    override fun drawLine(
        startX: Float,
        startY: Float,
        stopX: Float,
        stopY: Float,
        paint: Paint,
    ) {
        shape(paint, line = true) {
            move(startX, startY)
            line(stopX, stopY)
        }
    }

    override fun drawLines(
        pts: FloatArray,
        offset: Int,
        count: Int,
        paint: Paint,
    ) {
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

    override fun drawLines(
        pts: FloatArray,
        paint: Paint,
    ): Unit = drawLines(pts, 0, pts.size, paint)

    override fun drawPath(
        path: Path,
        paint: Paint,
    ) {
        val type = path.fillType
        if (type == Path.FillType.INVERSE_WINDING || type == Path.FillType.INVERSE_EVEN_ODD) {
            leftOut = true
            return
        }
        val writer = PathWriter(1f / density)
        if (!paths.write(path, writer)) {
            leftOut = true
            return
        }
        val d = writer.toString()
        if (d.isEmpty()) return
        pendingReach = writer.reach()
        if (shapes != null) {
            // A path that is a rectangle says so. Any other keeps its bounds, for a reader that
            // knows from the drawable which shape the path is.
            if (path.isRect(boxBounds)) {
                box(DrawnShape.RECT, boxBounds.left, boxBounds.top, boxBounds.right, boxBounds.bottom, 0f)
            } else {
                path.computeBounds(boxBounds, true)
                box(DrawnShape.PATH, boxBounds.left, boxBounds.top, boxBounds.right, boxBounds.bottom, 0f)
            }
        }
        emit(d, paint, line = false, evenOdd = type == Path.FillType.EVEN_ODD)
    }

    override fun drawPaint(paint: Paint): Unit = fillAll(paint)

    override fun drawColor(color: Int): Unit = fillAll(Paint().apply { this.color = color })

    override fun drawColor(
        color: Int,
        mode: PorterDuff.Mode,
    ) {
        when (mode) {
            PorterDuff.Mode.SRC_OVER, PorterDuff.Mode.SRC -> {
                drawColor(color)
            }

            // Wiping the canvas shows nothing.
            PorterDuff.Mode.CLEAR, PorterDuff.Mode.DST -> {}

            else -> {
                leftOut = true
            }
        }
    }

    override fun drawARGB(
        a: Int,
        r: Int,
        g: Int,
        b: Int,
    ): Unit = drawColor(Color.argb(a, r, g, b))

    override fun drawRGB(
        r: Int,
        g: Int,
        b: Int,
    ): Unit = drawColor(Color.rgb(r, g, b))

    /** Paint that covers the whole drawing. */
    private fun fillAll(paint: Paint) {
        val kept = matrix
        matrix = Matrix()
        drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint.apply { style = Paint.Style.FILL })
        matrix = kept
    }

    // ---- What is not recorded: pixels and text ----

    override fun drawBitmap(
        bitmap: Bitmap,
        left: Float,
        top: Float,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawBitmap(
        bitmap: Bitmap,
        src: Rect?,
        dst: RectF,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawBitmap(
        bitmap: Bitmap,
        src: Rect?,
        dst: Rect,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawBitmap(
        bitmap: Bitmap,
        matrix: Matrix,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawBitmapMesh(
        bitmap: Bitmap,
        meshWidth: Int,
        meshHeight: Int,
        verts: FloatArray,
        vertOffset: Int,
        colors: IntArray?,
        colorOffset: Int,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawPatch(
        patch: NinePatch,
        dst: Rect,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawPatch(
        patch: NinePatch,
        dst: RectF,
        paint: Paint?,
    ) {
        leftOut = true
    }

    override fun drawPicture(picture: Picture) {
        leftOut = true
    }

    override fun drawPicture(
        picture: Picture,
        dst: RectF,
    ) {
        leftOut = true
    }

    override fun drawPicture(
        picture: Picture,
        dst: Rect,
    ) {
        leftOut = true
    }

    override fun drawPoint(
        x: Float,
        y: Float,
        paint: Paint,
    ): Unit = dot(x, y, paint)

    override fun drawPoints(
        pts: FloatArray?,
        offset: Int,
        count: Int,
        paint: Paint,
    ) {
        if (!ofView || pts == null) {
            leftOut = true
            return
        }
        var i = offset
        while (i + 1 < offset + count && i + 1 < pts.size) {
            dot(pts[i], pts[i + 1], paint)
            i += 2
        }
    }

    override fun drawPoints(
        pts: FloatArray,
        paint: Paint,
    ): Unit = drawPoints(pts, 0, pts.size, paint)

    /**
     * A point is a dot as wide as the paint's stroke: round with a round cap and square with any
     * other, and filled whatever the paint's style. Material's slider draws its stop marks so.
     */
    private fun dot(
        x: Float,
        y: Float,
        paint: Paint,
    ) {
        if (!ofView) {
            leftOut = true
            return
        }
        val half = (if (paint.strokeWidth > 0f) paint.strokeWidth else 1f) / 2f
        val writer = PathWriter(1f / density)
        if (paint.strokeCap == Paint.Cap.ROUND) {
            writer.move(x - half, y)
            writer.arc(half, half, large = true, sweep = false, x + half, y)
            writer.arc(half, half, large = true, sweep = false, x - half, y)
        } else {
            writer.move(x - half, y - half)
            writer.line(x + half, y - half)
            writer.line(x + half, y + half)
            writer.line(x - half, y + half)
        }
        writer.close()
        pendingReach = writer.reach()
        emit(writer.toString(), paint, line = false, evenOdd = false, dot = true)
    }

    override fun drawDoubleRoundRect(
        outer: RectF,
        outerRx: Float,
        outerRy: Float,
        inner: RectF,
        innerRx: Float,
        innerRy: Float,
        paint: Paint,
    ) {
        leftOut = true
    }

    override fun drawDoubleRoundRect(
        outer: RectF,
        outerRadii: FloatArray,
        inner: RectF,
        innerRadii: FloatArray,
        paint: Paint,
    ) {
        leftOut = true
    }

    override fun drawVertices(
        mode: VertexMode,
        vertexCount: Int,
        verts: FloatArray,
        vertOffset: Int,
        texs: FloatArray?,
        texOffset: Int,
        colors: IntArray?,
        colorOffset: Int,
        indices: ShortArray?,
        indexOffset: Int,
        indexCount: Int,
        paint: Paint,
    ) {
        leftOut = true
    }

    override fun drawText(
        text: CharArray,
        index: Int,
        count: Int,
        x: Float,
        y: Float,
        paint: Paint,
    ): Unit = if (texts == null) wroteText() else wroteText(String(text, index, count), x, y, paint)

    override fun drawText(
        text: String,
        x: Float,
        y: Float,
        paint: Paint,
    ): Unit = wroteText(text, x, y, paint)

    override fun drawText(
        text: String,
        start: Int,
        end: Int,
        x: Float,
        y: Float,
        paint: Paint,
    ): Unit = if (texts == null) wroteText() else wroteText(text.substring(start, end), x, y, paint)

    override fun drawText(
        text: CharSequence,
        start: Int,
        end: Int,
        x: Float,
        y: Float,
        paint: Paint,
    ): Unit = if (texts == null) wroteText() else wroteText(text.subSequence(start, end).toString(), x, y, paint)

    override fun drawTextOnPath(
        text: CharArray,
        index: Int,
        count: Int,
        path: Path,
        hOffset: Float,
        vOffset: Float,
        paint: Paint,
    ): Unit = wroteText()

    override fun drawTextOnPath(
        text: String,
        path: Path,
        hOffset: Float,
        vOffset: Float,
        paint: Paint,
    ): Unit = wroteText()

    override fun drawTextRun(
        text: CharArray,
        index: Int,
        count: Int,
        contextIndex: Int,
        contextCount: Int,
        x: Float,
        y: Float,
        isRtl: Boolean,
        paint: Paint,
    ): Unit = if (texts == null) wroteText() else wroteText(String(text, index, count), x, y, paint)

    override fun drawTextRun(
        text: CharSequence,
        start: Int,
        end: Int,
        contextStart: Int,
        contextEnd: Int,
        x: Float,
        y: Float,
        isRtl: Boolean,
        paint: Paint,
    ): Unit = if (texts == null) wroteText() else wroteText(text.subSequence(start, end).toString(), x, y, paint)

    /** Text drawn in code is left out (feature spec 003, rule 6). */
    private fun wroteText() {
        leftOut = true
    }

    /**
     * Keeps a run of letters for [texts], where it was drawn: [x] is its left edge and [y] its
     * baseline, in the space of the transform in force. Letters that the transform turns or
     * skews are left out: a text wireframe stands upright.
     */
    private fun wroteText(
        text: String,
        x: Float,
        y: Float,
        paint: Paint,
    ) {
        val list = texts
        if (list == null) {
            leftOut = true
            return
        }
        if (text.isEmpty()) return
        matrix.getValues(values)
        val sx = values[Matrix.MSCALE_X]
        val sy = values[Matrix.MSCALE_Y]
        if (values[Matrix.MSKEW_X] != 0f || values[Matrix.MSKEW_Y] != 0f || !(sx > 0f) || !(sy > 0f)) {
            leftOut = true
            return
        }
        val color = paint.color
        val a = Math.round(Color.alpha(color) * alpha).coerceIn(0, 255)
        if (a == 0) return
        list
            .add(
                DrawnText(
                    text,
                    x * sx + values[Matrix.MTRANS_X],
                    y * sy + values[Matrix.MTRANS_Y],
                    sy,
                    TextPaint(paint),
                    (color and 0xFFFFFF) or (a shl 24),
                ),
            )
    }

    // ---- Writing shapes ----

    /** Notes that the shape about to be written is a box, given in the space of the transform in force. */
    private fun box(
        kind: Int,
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        radius: Float,
    ) {
        if (shapes == null) return
        boxKind = kind
        boxBounds.set(left, top, right, bottom)
        boxRadius = radius
    }

    /** Writes one shape that [build] outlines in pixels, local to the transform in force. */
    private inline fun shape(
        paint: Paint,
        line: Boolean = false,
        build: PathWriter.() -> Unit,
    ) {
        val writer = PathWriter(1f / density)
        writer.build()
        pendingReach = writer.reach()
        emit(writer.toString(), paint, line, evenOdd = false)
    }

    private fun emit(
        d: String,
        paint: Paint,
        line: Boolean,
        evenOdd: Boolean,
        dot: Boolean = false,
    ) {
        val shapeReach = pendingReach
        pendingReach = null
        val kind = boxKind
        boxKind = DrawnShape.OTHER
        val style = paint.style
        val fills = dot || (!line && style != Paint.Style.STROKE)
        val strokes = !dot && (line || style != Paint.Style.FILL)
        var color = paint.color
        var gradient: PaintGradient? = null
        val shader = paint.shader
        if (shader != null) {
            // The drawing code of a view may fill a shape with a gradient, which is recorded with
            // its first color (specs/format/wireframes.md#drawings, rule 4) where Android lets the
            // shader be read (feature spec 007, rules 29 and 43). A Compose drawing leaves it out,
            // as it always has.
            gradient = if (tints || ofView) PaintGradients.of(shader) else null
            if (gradient == null) {
                leftOut = true
                note(kind, fills, strokes, 0, paint, shader = true)
                return
            }
            // The paint's own color is not drawn, but its transparency is.
            color = (gradient.first and 0xFFFFFF) or (((gradient.first ushr 24) * paint.alpha + 127) / 255 shl 24)
        }
        if (tints) {
            val filter = paint.colorFilter
            if (filter != null) {
                val tinted = Tints.apply(filter, color)
                if (tinted == null) {
                    // A tint that cannot be read: the shape's color is not known.
                    leftOut = true
                    return
                }
                color = tinted
                // A tint over a gradient draws it in the tint's color.
                gradient = null
            }
        }
        val opacity = Color.alpha(color) / 255f * alpha
        val a = Math.round(opacity * 255f).coerceIn(0, 255)
        if (a == 0) return
        val hex = PathData.hex(color, a)
        // The gradient in the drawing's own space, as see-through as the paint and the layers around it draw it.
        val drawn = gradient?.faded(paint.alpha / 255f * alpha)?.mapped(matrix)
        note(kind, fills, strokes, (color and 0xFFFFFF) or (a shl 24), paint, shader = gradient != null, gradient = drawn)
        val path = linkedMapOf<String, Any?>("type" to "path", "d" to d)
        if (fills) {
            path["fill"] = hex
            if (evenOdd) path["fillRule"] = "evenodd"
        }
        if (strokes) {
            path["stroke"] = hex
            // A width of 0 is a line one pixel wide.
            val width = if (paint.strokeWidth > 0f) paint.strokeWidth else 1f
            PathData.round2(width / density).takeIf { it != 1f }?.let { path["strokeWidth"] = it }
            when (paint.strokeCap) {
                Paint.Cap.ROUND -> {
                    path["lineCap"] = "round"
                }

                Paint.Cap.SQUARE -> {
                    path["lineCap"] = "square"
                }

                else -> {}
            }
            when (paint.strokeJoin) {
                Paint.Join.ROUND -> {
                    path["lineJoin"] = "round"
                }

                Paint.Join.BEVEL -> {
                    path["lineJoin"] = "bevel"
                }

                else -> {}
            }
            if (paint.strokeJoin == Paint.Join.MITER && paint.strokeMiter != 4f) path["miterLimit"] = PathData.round2(paint.strokeMiter)
        }
        if (shapeReach != null && clips.isEmpty()) {
            val transform = transform()
            // A shape that is only moved reaches as far, moved.
            if (transform == null || (transform[0] == 1f && transform[1] == 0f && transform[2] == 0f && transform[3] == 1f)) {
                val dx = transform?.get(4) ?: 0f
                val dy = transform?.get(5) ?: 0f
                val half = if (strokes) (if (paint.strokeWidth > 0f) paint.strokeWidth else 1f) / density / 2f else 0f
                val moved =
                    Reach(
                        shapeReach.left + dx - half,
                        shapeReach.top + dy - half,
                        shapeReach.right + dx + half,
                        shapeReach.bottom + dy + half,
                    )
                reach = reach?.union(moved) ?: moved
                val points = Reach(shapeReach.left + dx, shapeReach.top + dy, shapeReach.right + dx, shapeReach.bottom + dy)
                pathReach = pathReach?.union(points) ?: points
            }
        }
        add(path, d.length)
    }

    /** Keeps the shape that was just drawn, in the drawing's own space, for [shapes]. */
    private fun note(
        kind: Int,
        fills: Boolean,
        strokes: Boolean,
        color: Int,
        paint: Paint,
        shader: Boolean,
        gradient: PaintGradient? = null,
    ) {
        val list = shapes ?: return
        var shape = kind
        val bounds = RectF(boxBounds)
        var radius = boxRadius
        var strokeWidth = if (strokes) (if (paint.strokeWidth > 0f) paint.strokeWidth else 1f) else 0f
        if (shape != DrawnShape.OTHER && !matrix.isIdentity) {
            matrix.getValues(values)
            // A box stays one only under a move and a scale.
            if (values[Matrix.MSKEW_X] != 0f || values[Matrix.MSKEW_Y] != 0f || values[Matrix.MPERSP_0] != 0f ||
                values[Matrix.MPERSP_1] != 0f
            ) {
                shape = DrawnShape.OTHER
            } else {
                matrix.mapRect(bounds)
                val sx = Math.abs(values[Matrix.MSCALE_X])
                val sy = Math.abs(values[Matrix.MSCALE_Y])
                if (radius > 0f && Math.abs(sx - sy) > 0.001f) shape = DrawnShape.OTHER
                radius *= sx
                strokeWidth *= sx
            }
        }
        // Both at once is a box that is filled and outlined in one color: its outline reaches past it.
        if (fills && strokes) shape = DrawnShape.OTHER
        list.add(DrawnShape(shape, bounds, radius, fills, strokes, color, strokeWidth, clips.isNotEmpty(), shader, gradient))
    }

    /** Puts [path] into the groups for the clips and transform in force, reusing the last ones when they are the same. */
    private fun add(
        path: Map<String, Any?>,
        length: Int,
    ) {
        val transform = transform()
        val key = if (clips.isEmpty() && transform == null) "" else clips.joinToString("|") + "#" + (transform?.joinToString(",") ?: "")
        val list =
            if (key == lastKey && lastList != null) {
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
        val result =
            listOf(
                PathData.round4(values[Matrix.MSCALE_X]),
                PathData.round4(values[Matrix.MSKEW_Y]),
                PathData.round4(values[Matrix.MSKEW_X]),
                PathData.round4(values[Matrix.MSCALE_Y]),
                PathData.round2(values[Matrix.MTRANS_X] / density),
                PathData.round2(values[Matrix.MTRANS_Y] / density),
            )
        return if (result == IDENTITY) null else result
    }

    private companion object {
        const val BIG = 1 shl 20
        val IDENTITY = listOf(1f, 0f, 0f, 1f, 0f, 0f)
    }
}

/** Writes SVG path data from coordinates in pixels, multiplied by [scale]. */
@RRMobileInternalApi
public class PathWriter(
    private val scale: Float,
) {
    private val out = StringBuilder()
    private var minX = Float.POSITIVE_INFINITY
    private var minY = Float.POSITIVE_INFINITY
    private var maxX = Float.NEGATIVE_INFINITY
    private var maxY = Float.NEGATIVE_INFINITY

    /**
     * How far the points written reach, scaled, or null when none was. The points of a curve
     * count, and of an arc only its end: what it bulges past them is not counted.
     */
    public fun reach(): Reach? = if (minX > maxX || !minX.isFinite() || !maxY.isFinite()) null else Reach(minX, minY, maxX, maxY)

    private fun point(
        x: Float,
        y: Float,
    ) {
        val sx = x * scale
        val sy = y * scale
        if (sx < minX) minX = sx
        if (sx > maxX) maxX = sx
        if (sy < minY) minY = sy
        if (sy > maxY) maxY = sy
    }

    public fun move(
        x: Float,
        y: Float,
    ): Unit = command('M', x, y)

    public fun line(
        x: Float,
        y: Float,
    ): Unit = command('L', x, y)

    public fun quad(
        x1: Float,
        y1: Float,
        x: Float,
        y: Float,
    ): Unit = command('Q', x1, y1, x, y)

    public fun cubic(
        x1: Float,
        y1: Float,
        x2: Float,
        y2: Float,
        x: Float,
        y: Float,
    ): Unit = command('C', x1, y1, x2, y2, x, y)

    public fun close() {
        out.append('Z')
    }

    public fun arc(
        rx: Float,
        ry: Float,
        large: Boolean,
        sweep: Boolean,
        x: Float,
        y: Float,
    ) {
        command('A', rx, ry, 0f)
        point(x, y)
        out.append(if (large) " 1" else " 0").append(if (sweep) " 1 " else " 0 ")
        PathData.number(out, x * scale)
        out.append(' ')
        PathData.number(out, y * scale)
    }

    private fun command(
        letter: Char,
        vararg numbers: Float,
    ) {
        // An arc's first three numbers are its radii and its turn, not a point.
        if (letter != 'A') for (index in 0 until numbers.size / 2) point(numbers[index * 2], numbers[index * 2 + 1])
        out.append(letter)
        numbers.forEachIndexed { index, value ->
            if (index > 0) out.append(' ')
            PathData.number(out, value * scale)
        }
    }

    override fun toString(): String = out.toString()
}

/**
 * What a color filter makes of a color. Android tints a drawable with a color filter on its
 * paint: the tint's color and a blend mode, almost always "the tint where the shape is".
 */
internal object Tints {
    private var colorOf: Method? = null
    private var modeOf: Method? = null
    private var looked = false

    /**
     * [color] as [filter] draws it. Null when the filter is a tint whose color cannot be read.
     * A filter of any other kind, such as a color matrix, is left out: the color stays.
     */
    fun apply(
        filter: ColorFilter,
        color: Int,
    ): Int? {
        if (Build.VERSION.SDK_INT >= 29 && filter is BlendModeColorFilter) return blended(filter, color)
        if (filter is PorterDuffColorFilter) {
            val tint = porterDuffColor(filter) ?: return null
            // Where the mode cannot be read it is taken to be the one a tint has by default.
            return when (porterDuffMode(filter) ?: PorterDuff.Mode.SRC_IN) {
                PorterDuff.Mode.SRC_IN -> srcIn(tint, color)
                PorterDuff.Mode.SRC_ATOP -> srcAtop(tint, color)
                PorterDuff.Mode.SRC -> tint
                PorterDuff.Mode.SRC_OVER -> srcOver(tint, color)
                PorterDuff.Mode.MULTIPLY -> modulate(tint, color)
                else -> color
            }
        }
        return color
    }

    // No `when` over BlendMode here: Kotlin would keep its table in a class that the
    // PorterDuff branch loads too, on Android versions that have no BlendMode.
    @RequiresApi(29)
    private fun blended(
        filter: BlendModeColorFilter,
        color: Int,
    ): Int {
        val mode = filter.mode
        val tint = filter.color
        return if (mode == BlendMode.SRC_IN) {
            srcIn(tint, color)
        } else if (mode == BlendMode.SRC_ATOP) {
            srcAtop(tint, color)
        } else if (mode == BlendMode.SRC) {
            tint
        } else if (mode == BlendMode.SRC_OVER) {
            srcOver(tint, color)
        } else if (mode == BlendMode.MODULATE) {
            modulate(tint, color)
        } else {
            color
        }
    }

    /** The tint where the shape is: the tint's color, as see-through as the two together. */
    fun srcIn(
        tint: Int,
        color: Int,
    ): Int = (tint and 0xFFFFFF) or (((tint ushr 24) * (color ushr 24) + 127) / 255 shl 24)

    /** The tint over the shape, as see-through as the shape. */
    fun srcAtop(
        tint: Int,
        color: Int,
    ): Int {
        val t = (tint ushr 24) / 255f

        fun mix(shift: Int): Int = Math.round(((tint shr shift) and 0xFF) * t + ((color shr shift) and 0xFF) * (1f - t)).coerceIn(0, 255)
        return ((color ushr 24) shl 24) or (mix(16) shl 16) or (mix(8) shl 8) or mix(0)
    }

    fun srcOver(
        tint: Int,
        color: Int,
    ): Int {
        val t = (tint ushr 24) / 255f
        val c = (color ushr 24) / 255f
        val a = t + c * (1f - t)
        if (a <= 0f) return 0

        fun mix(shift: Int): Int =
            Math.round((((tint shr shift) and 0xFF) * t + ((color shr shift) and 0xFF) * c * (1f - t)) / a).coerceIn(0, 255)
        return (Math.round(a * 255f).coerceIn(0, 255) shl 24) or (mix(16) shl 16) or (mix(8) shl 8) or mix(0)
    }

    fun modulate(
        tint: Int,
        color: Int,
    ): Int {
        fun mix(shift: Int): Int = (((tint ushr shift) and 0xFF) * ((color ushr shift) and 0xFF) + 127) / 255
        return (mix(24) shl 24) or (mix(16) shl 16) or (mix(8) shl 8) or mix(0)
    }

    /**
     * The color of a PorterDuffColorFilter. The class has kept `getColor()` and `getMode()` since
     * Android 5, but not as part of the SDK, so they are looked up by name, once. Where Android
     * does not hand them out, a tint of this kind cannot be read.
     */
    private fun porterDuffColor(filter: PorterDuffColorFilter): Int? {
        look()
        return try {
            colorOf?.invoke(filter) as? Int
        } catch (_: Throwable) {
            null
        }
    }

    private fun porterDuffMode(filter: PorterDuffColorFilter): PorterDuff.Mode? =
        try {
            modeOf?.invoke(filter) as? PorterDuff.Mode
        } catch (_: Throwable) {
            null
        }

    private fun look() {
        if (looked) return
        looked = true
        colorOf =
            try {
                PorterDuffColorFilter::class.java.getMethod("getColor")
            } catch (_: Throwable) {
                null
            }
        modeOf =
            try {
                PorterDuffColorFilter::class.java.getMethod("getMode")
            } catch (_: Throwable) {
                null
            }
    }
}

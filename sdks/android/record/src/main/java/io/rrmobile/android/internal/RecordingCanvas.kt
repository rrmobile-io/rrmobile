package io.rrmobile.android.internal

import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import io.rrmobile.android.internal.drawing.LetterCanvas
import io.rrmobile.android.internal.drawing.ShapeWriter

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
    /** The option `maxDrawingLength`. */
    longest: Int,
) : LetterCanvas(paths) {
    private val writer = ShapeWriter(this, longest)

    /** Paths that are not written down, each known by being the same object: the letters of a text. */
    internal var skipped: List<Path?>? = null

    /** The color of a path whose paint has a shader that Android does not let the recorder read, or null. */
    internal var shaded: ((Path, Paint) -> Int?)? = null

    /** The shapes of this drawing, when asked for with [reset]. */
    public val shapes: ArrayList<DrawnShape>? get() = writer.shapes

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
        resetSpace(density, width, height, originX, originY, ofView)
        writer.tints = tints
        writer.ofView = ofView
        this.texts = if (texts) ArrayList(2) else null
        writer.reset(boxes)
        leftOut = false
    }

    override fun startGroup(): Unit = writer.startGroup()

    /** From here on the drawing is over the view's content. */
    public fun content(): Unit = writer.content()

    public fun result(): Drawn = writer.result()

    // ---- Shapes ----

    override fun drawRect(
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        paint: Paint,
    ) {
        writer.box(DrawnShape.RECT, left, top, right, bottom, 0f)
        shape(paint) {
            move(left, top)
            line(right, top)
            line(right, bottom)
            line(left, bottom)
            close()
        }
    }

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
        if (Math.abs(x - y) < 0.01f) writer.box(DrawnShape.ROUND_RECT, left, top, right, bottom, x)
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
        writer.box(DrawnShape.OVAL, left, top, right, bottom, minOf(rx, ry))
        shape(paint) {
            move(left, cy)
            arc(rx, ry, large = true, sweep = false, right, cy)
            arc(rx, ry, large = true, sweep = false, left, cy)
            close()
        }
    }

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

    override fun drawPath(
        path: Path,
        paint: Paint,
    ) {
        if (skipped?.any { it === path } == true) {
            leftOut = true
            return
        }
        val type = path.fillType
        if (type == Path.FillType.INVERSE_WINDING || type == Path.FillType.INVERSE_EVEN_ODD) {
            leftOut = true
            return
        }
        val pathWriter = PathWriter(1f / density)
        if (!paths.write(path, pathWriter)) {
            leftOut = true
            return
        }
        val d = pathWriter.toString()
        if (d.isEmpty()) return
        if (writer.shapes != null) {
            // A path that is a rectangle says so. Any other keeps its bounds, for a reader that
            // knows from the drawable which shape the path is.
            if (path.isRect(writer.boxBounds)) {
                writer
                    .box(DrawnShape.RECT, writer.boxBounds.left, writer.boxBounds.top, writer.boxBounds.right, writer.boxBounds.bottom, 0f)
            } else {
                path.computeBounds(writer.boxBounds, true)
                writer
                    .box(DrawnShape.PATH, writer.boxBounds.left, writer.boxBounds.top, writer.boxBounds.right, writer.boxBounds.bottom, 0f)
            }
        }
        val evenOdd = type == Path.FillType.EVEN_ODD
        writer.emit(d, paint, line = false, evenOdd, shapeReach = pathWriter.reach(), unread = shaded?.let { { it(path, paint) } })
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

    /** Paint that covers the whole drawing. */
    private fun fillAll(paint: Paint) {
        val kept = matrix
        matrix = Matrix()
        drawRect(0f, 0f, width.toFloat(), height.toFloat(), paint.apply { style = Paint.Style.FILL })
        matrix = kept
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
        if (!writer.ofView || pts == null) {
            leftOut = true
            return
        }
        var i = offset
        while (i + 1 < offset + count && i + 1 < pts.size) {
            dot(pts[i], pts[i + 1], paint)
            i += 2
        }
    }

    /**
     * A point is a dot as wide as the paint's stroke: round with a round cap and square with any
     * other, and filled whatever the paint's style. Material's slider draws its stop marks so.
     */
    private fun dot(
        x: Float,
        y: Float,
        paint: Paint,
    ) {
        if (!writer.ofView) {
            leftOut = true
            return
        }
        val half = (if (paint.strokeWidth > 0f) paint.strokeWidth else 1f) / 2f
        val outline = PathWriter(1f / density)
        if (paint.strokeCap == Paint.Cap.ROUND) {
            outline.move(x - half, y)
            outline.arc(half, half, large = true, sweep = false, x + half, y)
            outline.arc(half, half, large = true, sweep = false, x - half, y)
        } else {
            outline.move(x - half, y - half)
            outline.line(x + half, y - half)
            outline.line(x + half, y + half)
            outline.line(x - half, y + half)
        }
        outline.close()
        writer.emit(outline.toString(), paint, line = false, evenOdd = false, shapeReach = outline.reach(), dot = true)
    }

    /** Writes one shape that [build] outlines in pixels, local to the transform in force. */
    private inline fun shape(
        paint: Paint,
        line: Boolean = false,
        build: PathWriter.() -> Unit,
    ) {
        val outline = PathWriter(1f / density)
        outline.build()
        writer.emit(outline.toString(), paint, line, evenOdd = false, shapeReach = outline.reach())
    }
}

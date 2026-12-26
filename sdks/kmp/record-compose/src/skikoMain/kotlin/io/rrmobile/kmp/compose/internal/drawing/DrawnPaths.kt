package io.rrmobile.kmp.compose.internal.drawing

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Matrix
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.PointMode
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.graphics.toArgb
import io.rrmobile.kmp.compose.internal.hex
import io.rrmobile.kmp.compose.internal.number
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin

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
 * What drawing code drew, written down as paths of the format, in points. A group holds the paths
 * drawn under the same clips and transform.
 */
internal open class DrawnPaths(
    protected val scale: Float,
    /** The option `maxDrawingLength`: more path data than this in all leaves the drawing out. */
    private val longest: Int,
) {
    protected var matrix = Matrix()
    protected var clips: List<String> = emptyList()

    /** How see-through the layers around a shape make it. */
    protected var alpha = 1f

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
        if (characters > longest) return Drawn(null, null, leftOut = true)

        fun drawing(list: List<Map<String, Any?>>): Map<String, Any?>? =
            if (list.isEmpty()) {
                null
            } else {
                linkedMapOf(
                    "width" to number(size.width * scale),
                    "height" to number(size.height * scale),
                    "children" to list,
                )
            }
        return Drawn(drawing(behind), drawing(over), leftOut)
    }

    protected fun clip(data: String) {
        clips = clips + data
        lastKey = null
    }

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
            val width = number((if (pen.width > 0f) pen.width else 1f) * scale)
            if (width != 1.0) path["strokeWidth"] = width
            when (pen.cap) {
                StrokeCap.Round -> path["lineCap"] = "round"
                StrokeCap.Square -> path["lineCap"] = "square"
            }
            when (pen.join) {
                StrokeJoin.Round -> path["lineJoin"] = "round"
                StrokeJoin.Bevel -> path["lineJoin"] = "bevel"
                else -> if (pen.miter != 4f) path["miterLimit"] = number(pen.miter)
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
        val result = listOf(round4(v[0]), round4(v[1]), round4(v[4]), round4(v[5]), number(v[12] * scale), number(v[13] * scale))
        return if (result == IDENTITY) null else result
    }

    private companion object {
        val IDENTITY = listOf(1.0, 0.0, 0.0, 1.0, 0.0, 0.0)
    }
}

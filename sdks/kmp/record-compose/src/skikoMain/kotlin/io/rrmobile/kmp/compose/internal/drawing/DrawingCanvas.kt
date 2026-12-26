package io.rrmobile.kmp.compose.internal.drawing

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Canvas
import androidx.compose.ui.graphics.ClipOp
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Matrix
import androidx.compose.ui.graphics.Paint
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PointMode
import androidx.compose.ui.graphics.Vertices
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize

/**
 * The canvas the drawing code of a node runs into. It draws nothing: it follows how the
 * drawing was moved, turned, resized and cut, and writes each shape down ([DrawnPaths]).
 */
internal class DrawingCanvas(
    scale: Float,
    longest: Int,
) : DrawnPaths(scale, longest),
    Canvas {
    private class State(
        val matrix: Matrix,
        val clips: List<String>,
        val alpha: Float,
    )

    private val saved = ArrayList<State>()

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
}

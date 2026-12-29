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

/** A canvas that draws nothing. It only follows how the drawing was moved, turned and cut. */
internal class SinkCanvas : Canvas {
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
        val sameShape = v[0] == 1f && v[1] == 0f && v[4] == 0f && v[5] == 1f
        val samePlace = v[12] == 0f && v[13] == 0f
        if (sameShape && samePlace) return null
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

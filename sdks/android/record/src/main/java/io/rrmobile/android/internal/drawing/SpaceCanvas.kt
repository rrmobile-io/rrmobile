package io.rrmobile.android.internal.drawing

import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.PathSegments
import io.rrmobile.android.internal.PathWriter
import io.rrmobile.android.internal.RRMobileInternalApi
import io.rrmobile.android.internal.RecordingCanvas

/**
 * The space a [RecordingCanvas] is drawn in: the transform, the clips and the layers in force,
 * which it keeps itself, because nothing is ever drawn on the canvas underneath.
 */
@RRMobileInternalApi
public abstract class SpaceCanvas internal constructor(
    private val paths: PathSegments,
) : BaseCanvas() {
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

    internal var density = 1f
    internal var width = 0
    internal var height = 0
    private val saved = ArrayList<State>()
    internal var matrix = Matrix()
    internal var clips: List<String> = emptyList()
        private set
    internal var alpha = 1f
        private set

    /** The part of the drawing that the rectangles clipped so far leave, in its pixels. Kept for a view. */
    private var clipBox: RectF? = null

    /** A layer of this drawing is mixed with what is under it in another way than being drawn over it, as a mask is. */
    internal var mixed = false
        private set

    private val inverse = Matrix()
    private val mapped = RectF()

    /** Starts a drawing of [width] by [height] pixels whose top left corner is at ([originX], [originY]). */
    internal fun resetSpace(
        density: Float,
        width: Int,
        height: Int,
        originX: Float,
        originY: Float,
        ofView: Boolean,
    ) {
        this.density = density
        this.width = width
        this.height = height
        clipBox = if (ofView) RectF(0f, 0f, width.toFloat(), height.toFloat()) else null
        saved.clear()
        matrix = Matrix()
        if (originX != 0f || originY != 0f) matrix.setTranslate(-originX, -originY)
        clips = emptyList()
        alpha = 1f
        mixed = false
    }

    /** The clips in force changed: the next shape goes into a group of its own. */
    internal abstract fun startGroup()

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
        if (paint != null) {
            alpha *= paint.alpha / 255f
            if (paint.xfermode != null) mixed = true
        }
        return count
    }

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
        startGroup()
    }

    /** The transform in force, in points, as `[a, b, c, d, e, f]`. Null when it changes nothing. */
    internal fun transform(): List<Float>? {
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

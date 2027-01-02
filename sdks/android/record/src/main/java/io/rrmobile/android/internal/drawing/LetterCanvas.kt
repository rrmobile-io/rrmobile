package io.rrmobile.android.internal.drawing

import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.text.TextPaint
import io.rrmobile.android.internal.DrawnText
import io.rrmobile.android.internal.PathSegments
import io.rrmobile.android.internal.RRMobileInternalApi
import io.rrmobile.android.internal.RecordingCanvas

/** The letters a [RecordingCanvas] is asked to draw: kept when they were asked for, and otherwise left out. */
@RRMobileInternalApi
public abstract class LetterCanvas internal constructor(
    paths: PathSegments,
) : SpaceCanvas(paths) {
    /** The letters this drawing was asked to draw, when asked for with [RecordingCanvas.reset]. Otherwise letters are left out. */
    public var texts: ArrayList<DrawnText>? = null
        internal set

    private val values = FloatArray(9)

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
        val skewed = values[Matrix.MSKEW_X] != 0f || values[Matrix.MSKEW_Y] != 0f
        if (skewed || !(sx > 0f) || !(sy > 0f)) {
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
}

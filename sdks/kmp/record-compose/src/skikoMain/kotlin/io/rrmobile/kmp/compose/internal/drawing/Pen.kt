package io.rrmobile.kmp.compose.internal.drawing

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Paint
import androidx.compose.ui.graphics.PaintingStyle
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawStyle
import androidx.compose.ui.graphics.drawscope.Fill
import androidx.compose.ui.graphics.drawscope.Stroke

/** How a shape is painted: filled, or drawn as a line of [width] pixels. A [color] of `null` could not be read. */
internal class Pen(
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

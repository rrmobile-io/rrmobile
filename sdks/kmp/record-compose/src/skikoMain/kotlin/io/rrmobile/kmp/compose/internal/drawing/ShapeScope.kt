package io.rrmobile.kmp.compose.internal.drawing

import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.DrawStyle
import androidx.compose.ui.graphics.drawscope.Fill
import androidx.compose.ui.graphics.drawscope.Stroke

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

/** The scope a node draws on while its shapes are read. */
internal class ShapeScope(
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

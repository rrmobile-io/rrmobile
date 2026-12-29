package io.rrmobile.kmp.compose.internal.boxes

import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.unit.Dp
import io.rrmobile.kmp.compose.internal.ComposeInternals
import io.rrmobile.kmp.compose.internal.NEAR
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.compose.internal.colorOf
import io.rrmobile.kmp.compose.internal.drawing.FilledShape
import io.rrmobile.kmp.compose.internal.drawing.roundedRect
import io.rrmobile.kmp.compose.internal.gradientOf
import io.rrmobile.kmp.compose.internal.hex
import io.rrmobile.kmp.compose.internal.number
import io.rrmobile.kmp.compose.internal.over
import io.rrmobile.kmp.internal.Wireframe
import kotlin.math.abs
import kotlin.math.ceil

/** Writes what a node's modifiers say and draw into the style of its boxes. */
internal class BoxStyles(
    private val state: ReadState,
) {
    private val scale get() = state.scale

    /**
     * A border, from what the modifier says about itself: its width, its color and its shape.
     * False when it does not say, and the border is then read from what its node draws.
     */
    fun border(
        box: Box,
        values: Map<String, Any?>,
        size: Size,
        info: LayoutInfo,
    ): Boolean {
        val width = values["width"] as? Dp ?: return false
        val brush = values["brush"] as? Brush ?: (values["color"] as? Color)?.let { SolidColor(it) } ?: return false
        val color = colorOf(brush, 1f) ?: return false
        // Compose draws a border in whole pixels, a hairline one pixel wide, and never wider than half the box.
        val pixels = if (width == Dp.Hairline) 1f else ceil(width.value * info.density.density)
        val stroke = minOf(pixels, ceil(minOf(size.width, size.height) / 2))
        if (!(stroke > 0f)) return true
        box.style["borderWidth"] = number(stroke / scale)
        box.style["borderColor"] = color
        (values["shape"] as? Shape)?.let { radius(box, it, size, info) }
        return true
    }

    fun layer(
        box: Box,
        size: Size,
        info: LayoutInfo,
        alpha: Float,
        scaleX: Float,
        scaleY: Float,
        rotation: Float,
        moveX: Float,
        moveY: Float,
        elevation: Float,
        shape: Shape?,
        clip: Boolean,
        origin: TransformOrigin?,
    ) {
        if (alpha < 1f) {
            box.style["opacity"] = number(alpha * ((box.style["opacity"] as? Double)?.toFloat() ?: 1f))
            box.layered = true
        }
        if (clip) {
            box.style["clip"] = true
            if (shape != null) clip(box, shape, size, info)
        }
        if (elevation > 0f) {
            box.style["elevation"] = number(elevation / scale)
            if (shape != null) radius(box, shape, size, info)
        }
        if (rotation != 0f || scaleX != 1f || scaleY != 1f) {
            box.style["transform"] = transformOf(rotation, scaleX, scaleY, origin)
            box.layered = true
        }
        // A move is recorded in x and y, not as a transform.
        box.moveX += moveX
        box.moveY += moveY
    }

    private fun transformOf(
        rotation: Float,
        scaleX: Float,
        scaleY: Float,
        origin: TransformOrigin?,
    ): Map<String, Any?> {
        val transform = LinkedHashMap<String, Any?>()
        if (rotation != 0f) transform["rotation"] = number(rotation)
        if (scaleX != 1f) transform["scaleX"] = number(scaleX)
        if (scaleY != 1f) transform["scaleY"] = number(scaleY)
        if (origin != null && (origin.pivotFractionX != 0.5f || origin.pivotFractionY != 0.5f)) {
            transform["originX"] = number(origin.pivotFractionX)
            transform["originY"] = number(origin.pivotFractionY)
        }
        return transform
    }

    /** Cuts the box off at [shape], which can leave only a part of it. */
    private fun clip(
        box: Box,
        shape: Shape,
        size: Size,
        info: LayoutInfo,
    ) {
        val (bounds, corners) = cornersOf(shape, size, info) ?: return
        val shown = bounds.intersect(Rect(0f, 0f, size.width, size.height))
        val whole = fills(shown, size)
        // What was drawn in this box before the clip is not cut off, so the box then stays whole.
        if (!whole && !box.painted && !shown.isEmpty) box.part = shown
        if (whole || box.part != null) corners(box, corners)
    }

    fun radius(
        box: Box,
        shape: Shape,
        size: Size,
        info: LayoutInfo,
    ) {
        val (bounds, corners) = cornersOf(shape, size, info) ?: return
        if (fills(bounds, size)) corners(box, corners)
    }

    private fun fills(
        bounds: Rect,
        size: Size,
    ): Boolean =
        abs(bounds.left) < NEAR && abs(bounds.top) < NEAR && abs(bounds.right - size.width) < NEAR &&
            abs(bounds.bottom - size.height) < NEAR

    private fun corners(
        box: Box,
        corners: List<Float>,
    ) {
        if ("borderRadius" in box.style || corners.all { it <= 0f }) return
        box.style["borderRadius"] = if (corners.all { it == corners[0] }) number(corners[0] / scale) else corners.map { number(it / scale) }
    }

    /**
     * The rectangle a shape fills and its four corner radii, in pixels. An outline that is a path
     * counts as a rounded rectangle when the path is one. Any other shape has none, and is
     * recorded as a rectangle (specs/platforms/android.md, "Boxes of one view", rule 13).
     */
    private fun cornersOf(
        shape: Shape,
        size: Size,
        info: LayoutInfo,
    ): Pair<Rect, List<Float>>? =
        try {
            when (val outline = shape.createOutline(size, info.layoutDirection, info.density)) {
                is Outline.Rectangle -> {
                    outline.rect to listOf(0f, 0f, 0f, 0f)
                }

                is Outline.Rounded -> {
                    val rect = outline.roundRect
                    Rect(rect.left, rect.top, rect.right, rect.bottom) to
                        listOf(
                            rect.topLeftCornerRadius.x,
                            rect.topRightCornerRadius.x,
                            rect.bottomRightCornerRadius.x,
                            rect.bottomLeftCornerRadius.x,
                        )
                }

                is Outline.Generic -> {
                    roundedRect(outline.path)?.let { it.first to it.second.toList() }
                }
            }
        } catch (_: Throwable) {
            null
        }

    /** Puts one drawn shape on its box. True when it became a wireframe of its own. */
    fun drawn(
        box: Box,
        shape: FilledShape,
        size: Size,
        info: LayoutInfo,
        part: Int,
    ): Boolean {
        val half = (shape.stroke ?: 0f) / 2
        val bounds = Rect(shape.bounds.left - half, shape.bounds.top - half, shape.bounds.right + half, shape.bounds.bottom + half)
        if (bounds.width <= 0f || bounds.height <= 0f) return false
        val whole =
            abs(bounds.left) < NEAR && abs(bounds.top) < NEAR && abs(bounds.right - size.width) < NEAR &&
                abs(bounds.bottom - size.height) < NEAR
        val radius = shape.radius?.let { if (it > 0f) it + half else 0f }
        val style: MutableMap<String, Any?>
        var made = false
        if (whole && (shape.stroke != null || !shape.afterContent)) {
            style = box.style
        } else {
            val wireframe = Wireframe(id(info, part), "view")
            wireframe.x = (bounds.left / scale).toDouble()
            wireframe.y = (bounds.top / scale).toDouble()
            wireframe.width = (bounds.width / scale).toDouble()
            wireframe.height = (bounds.height / scale).toDouble()
            (if (shape.afterContent) box.over else box.under).add(wireframe)
            style = wireframe.style
            made = true
        }
        val radii = shape.radii
        if (radii != null) {
            // A shape whose corners differ: top left, top right, bottom right, bottom left.
            if ("borderRadius" !in style) style["borderRadius"] = radii.map { number((if (it > 0f) it + half else 0f) / scale) }
        } else if (radius != null && radius > 0f && "borderRadius" !in style) {
            style["borderRadius"] = number(radius / scale)
        }
        if (shape.stroke != null) {
            style["borderWidth"] = number(shape.stroke / scale)
            colorOf(shape.brush, shape.alpha)?.let { style["borderColor"] = it }
            return made
        }
        val brush = shape.brush
        if (brush is SolidColor) {
            val color = brush.value.copy(alpha = brush.value.alpha * shape.alpha)
            val under = style[BACKGROUND] as? Color
            val mixed = if (under == null) color else over(color, under)
            // Kept only on a box, which takes it out again: a wireframe of the shape's own is recorded as it is.
            if (!made) style[BACKGROUND] = mixed
            style["backgroundColor"] = hex(mixed)
        } else {
            val gradient = ComposeInternals.gradient(brush)
            if (gradient != null) {
                gradientOf(gradient, bounds.size, shape.alpha, scale)?.let { style["backgroundGradient"] = it }
            } else {
                colorOf(brush, shape.alpha)?.let { style["backgroundColor"] = it }
            }
        }
        return made
    }

    private fun id(
        info: LayoutInfo,
        part: Int,
    ): Int = state.id(info, part)
}

package io.rrmobile.android.compose.internal.style

import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.GraphicsLayerScope
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.unit.IntSize
import io.rrmobile.android.compose.internal.round1
import io.rrmobile.android.compose.internal.round3
import io.rrmobile.android.compose.internal.toPoints
import io.rrmobile.android.internal.Reflection

/**
 * Turns Compose's style modifiers into the style of a wireframe.
 *
 * Compose keeps what `background`, `border`, `clip`, `graphicsLayer` and
 * `shadow` were given in private fields of internal classes. Those are read
 * by class name and field name; the names were checked against Compose UI and
 * Foundation 1.13.1. A modifier this reader does not know is ignored, apart
 * from the graphics layer it may place what is inside it in ([placedLayer]).
 */
internal class StyleReader(
    private val density: Float,
    private val brushes: BrushReader,
    private val reflection: Reflection,
) {
    private val shapes = ShapeReader(density)

    /** Adds what [modifier] draws to [style]. [size] is the size of the box it draws in, in pixels. */
    fun read(
        modifier: Any,
        size: IntSize,
        node: LayoutInfo,
        style: LayerStyle,
    ) {
        when (modifier.javaClass.name) {
            BACKGROUND -> {
                background(modifier, size, node, style)
            }

            BORDER -> {
                border(modifier, size, node, style)
            }

            GRAPHICS_LAYER -> {
                layer(
                    style,
                    size,
                    node,
                    alpha = reflection.get(modifier, "alpha") as? Float ?: 1f,
                    clip = reflection.get(modifier, "clip") as? Boolean ?: false,
                    shape = reflection.get(modifier, "shape"),
                    rotation = reflection.get(modifier, "rotationZ") as? Float ?: 0f,
                    scaleX = reflection.get(modifier, "scaleX") as? Float ?: 1f,
                    scaleY = reflection.get(modifier, "scaleY") as? Float ?: 1f,
                    elevationPixels = reflection.get(modifier, "shadowElevation") as? Float ?: 0f,
                    origin = (reflection.get(modifier, "transformOrigin") as? Long)?.let { Packed.x(it) to Packed.y(it) },
                )
            }

            BLOCK_GRAPHICS_LAYER -> {
                blockLayer(modifier, size, node, style)
            }

            SCROLLING_LAYOUT -> {
                style.scroll = true
                style.scrollVertical = reflection.get(modifier, "isVertical") as? Boolean ?: true
            }

            SHADOW -> {
                style.hasLayer = true
                val elevation = reflection.get(modifier, "elevation") as? Float ?: 0f
                if (elevation > 0f) {
                    style.elevation = round1(elevation)
                    radius(reflection.get(modifier, "shape"), size, node)?.let { style.borderRadius = it }
                }
                if (reflection.get(modifier, "clip") == true) clip(style, reflection.get(modifier, "shape"), size, node)
            }
        }
    }

    /**
     * Adds to [style] the graphics layer that a modifier this reader does not know placed the box
     * [coordinates] in, as Material's `carouselParallaxScrollEffect` does. Only its opacity, its
     * clip and its shadow are read: the box's position on the screen already includes the layer's
     * move, turn and scale.
     */
    fun placedLayer(
        coordinates: LayoutCoordinates,
        node: LayoutInfo,
        style: LayerStyle,
    ) {
        @Suppress("UNCHECKED_CAST")
        val block = reflection.get(coordinates, "layerBlock") as? (GraphicsLayerScope.() -> Unit) ?: return
        val size = coordinates.size
        val scope = LayerProbe(node.density.density, node.density.fontScale, Size(size.width.toFloat(), size.height.toFloat()))
        try {
            scope.block()
        } catch (_: Throwable) {
            return
        }
        if (scope.alpha != 1f) style.opacity *= scope.alpha.coerceIn(0f, 1f)
        if (scope.clip) clip(style, scope.shape, size, node)
        if (scope.shadowElevation > 0f) {
            style.elevation = toPoints(scope.shadowElevation, density)
            radius(scope.shape, size, node)?.let { style.borderRadius = it }
        }
    }

    /** True for a modifier that puts what is inside it in a graphics layer. */
    fun isLayer(modifier: Any): Boolean =
        when (modifier.javaClass.name) {
            GRAPHICS_LAYER, BLOCK_GRAPHICS_LAYER, SHADOW -> true
            else -> false
        }

    private fun background(
        modifier: Any,
        size: IntSize,
        node: LayoutInfo,
        style: LayerStyle,
    ) {
        val alpha = reflection.get(modifier, "alpha") as? Float ?: 1f
        val brush = reflection.get(modifier, "brush")
        val color = (reflection.get(modifier, "color") as? Long)?.let { Color(it.toULong()) }
        var painted = false
        if (color != null && color.isSpecified) {
            hex(color, 1f)?.let {
                style.backgroundColor = it
                painted = true
            }
        } else if (brush != null) {
            painted = brushes.background(brush, alpha, size, style)
        }
        if (painted) radius(reflection.get(modifier, "shape"), size, node)?.let { style.borderRadius = it }
    }

    private fun border(
        modifier: Any,
        size: IntSize,
        node: LayoutInfo,
        style: LayerStyle,
    ) {
        // The width is a Dp, which is already in points.
        val width = reflection.get(modifier, "width") as? Float ?: return
        if (!(width > 0f)) return
        val brush = reflection.get(modifier, "brush") ?: return
        val color = brushes.color(brush) ?: return
        style.borderColor = hex(color, 1f) ?: return
        style.borderWidth = round1(width)
        radius(reflection.get(modifier, "shape"), size, node)?.let { style.borderRadius = it }
    }

    /** `graphicsLayer { }` takes a block instead of values. Running it on a scope of our own gives the values. */
    private fun blockLayer(
        modifier: Any,
        size: IntSize,
        node: LayoutInfo,
        style: LayerStyle,
    ) {
        @Suppress("UNCHECKED_CAST")
        val block = reflection.get(modifier, "block") as? (GraphicsLayerScope.() -> Unit)
        val scope = LayerProbe(node.density.density, node.density.fontScale, Size(size.width.toFloat(), size.height.toFloat()))
        if (block != null) {
            try {
                scope.block()
            } catch (_: Throwable) {
                // The app's block failed outside Compose's own frame. Record the layer with no values.
            }
        }
        layer(
            style,
            size,
            node,
            alpha = scope.alpha,
            clip = scope.clip,
            shape = scope.shape,
            rotation = scope.rotationZ,
            scaleX = scope.scaleX,
            scaleY = scope.scaleY,
            elevationPixels = scope.shadowElevation,
            origin = scope.transformOrigin.pivotFractionX to scope.transformOrigin.pivotFractionY,
        )
    }

    private fun layer(
        style: LayerStyle,
        size: IntSize,
        node: LayoutInfo,
        alpha: Float,
        clip: Boolean,
        shape: Any?,
        rotation: Float,
        scaleX: Float,
        scaleY: Float,
        elevationPixels: Float,
        origin: Pair<Float, Float>?,
    ) {
        style.hasLayer = true
        if (alpha != 1f) style.opacity *= alpha.coerceIn(0f, 1f)
        if (clip) clip(style, shape, size, node)
        if (elevationPixels > 0f) {
            style.elevation = toPoints(elevationPixels, density)
            radius(shape, size, node)?.let { style.borderRadius = it }
        }
        if (rotation != 0f || scaleX != 1f || scaleY != 1f) {
            val transform = LinkedHashMap<String, Any?>()
            if (rotation != 0f) transform["rotation"] = round1(rotation)
            if (scaleX != 1f) transform["scaleX"] = round3(scaleX)
            if (scaleY != 1f) transform["scaleY"] = round3(scaleY)
            if (origin != null && (origin.first != 0.5f || origin.second != 0.5f)) {
                transform["originX"] = round3(origin.first)
                transform["originY"] = round3(origin.second)
            }
            style.transform = transform
        }
    }

    /**
     * Cuts what is inside the box off at [shape]. A shape that covers only part of the box, such
     * as the mask of a Material carousel item, gives the part it covers ([LayerStyle.clipPart]).
     */
    private fun clip(
        style: LayerStyle,
        shape: Any?,
        size: IntSize,
        node: LayoutInfo,
    ) {
        style.clip = true
        val corners = shapes.corners(shape, size, node) ?: return
        corners.radius?.let { style.borderRadius = it }
        style.clipPart = corners.part
    }

    /** The corner radius of a shape in a box of [size]. A shape that is not a rounded rectangle has none. */
    private fun radius(
        shape: Any?,
        size: IntSize,
        node: LayoutInfo,
    ): Any? = shapes.corners(shape, size, node)?.radius

    private companion object {
        const val BACKGROUND = "androidx.compose.foundation.BackgroundElement"
        const val BORDER = "androidx.compose.foundation.BorderModifierNodeElement"
        const val GRAPHICS_LAYER = "androidx.compose.ui.graphics.GraphicsLayerElement"
        const val BLOCK_GRAPHICS_LAYER = "androidx.compose.ui.graphics.BlockGraphicsLayerElement"
        const val SHADOW = "androidx.compose.ui.draw.ShadowGraphicsLayerElement"
        const val SCROLLING_LAYOUT = "androidx.compose.foundation.ScrollingLayoutElement"
    }
}

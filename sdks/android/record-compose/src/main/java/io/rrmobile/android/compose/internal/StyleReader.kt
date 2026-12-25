package io.rrmobile.android.compose.internal

import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.GraphicsLayerScope
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathSegment
import androidx.compose.ui.graphics.RectangleShape
import androidx.compose.ui.graphics.RenderEffect
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.colorspace.ColorSpaces
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.unit.IntSize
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
    private val reflection: Reflection,
) {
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
            style.elevation = points(scope.shadowElevation)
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
            painted = brush(brush, alpha, size, style)
        }
        if (painted) radius(reflection.get(modifier, "shape"), size, node)?.let { style.borderRadius = it }
    }

    /** Reads a brush into the background. False when it paints nothing this reader can record. */
    private fun brush(
        brush: Any,
        alpha: Float,
        size: IntSize,
        style: LayerStyle,
    ): Boolean {
        when (brush.javaClass.name) {
            SOLID_COLOR -> {
                val color = (reflection.get(brush, "value") as? Long)?.let { Color(it.toULong()) } ?: return false
                style.backgroundColor = hex(color, alpha) ?: return false
            }

            LINEAR_GRADIENT, RADIAL_GRADIENT -> {
                val box = Size(size.width.toFloat(), size.height.toFloat())
                style.backgroundGradient = gradient(brush, alpha, box, size) ?: return false
            }

            else -> {
                // A sweep gradient, or any other brush with a list of colors: its first color.
                @Suppress("UNCHECKED_CAST")
                val first = (reflection.get(brush, "colors") as? List<Color>)?.firstOrNull() ?: return false
                style.backgroundColor = hex(first, alpha) ?: return false
            }
        }
        return true
    }

    /**
     * A linear or radial gradient brush as the format writes it. [painted] is the area, in pixels,
     * the brush was spread over, and [box] the wireframe's box: positions are fractions of the
     * box, and lie outside 0 to 1 where the brush was spread over more than the box. Null for
     * any other brush.
     */
    fun gradient(
        brush: Any,
        alpha: Float,
        painted: Size,
        box: IntSize,
    ): Map<String, Any?>? {
        // Compose puts an end left at infinity at the far edge of what is painted, and a center
        // left unspecified in its middle.
        fun x(
            value: Float,
            unspecified: Float,
        ) = fraction(resolve(value, painted.width, unspecified), box.width, unspecified)

        fun y(
            value: Float,
            unspecified: Float,
        ) = fraction(resolve(value, painted.height, unspecified), box.height, unspecified)
        return when (brush.javaClass.name) {
            LINEAR_GRADIENT -> {
                val stops = stops(brush, alpha) ?: return null
                val start = reflection.get(brush, "start") as? Long ?: return null
                val end = reflection.get(brush, "end") as? Long ?: return null
                linkedMapOf(
                    "type" to "linear",
                    "stops" to stops,
                    "from" to listOf(x(Packed.x(start), 0f), y(Packed.y(start), 0f)),
                    "to" to listOf(x(Packed.x(end), 1f), y(Packed.y(end), 1f)),
                )
            }

            RADIAL_GRADIENT -> {
                val stops = stops(brush, alpha) ?: return null
                val center = reflection.get(brush, "center") as? Long ?: return null
                val radius = reflection.get(brush, "radius") as? Float ?: Float.POSITIVE_INFINITY
                // Compose's default radius reaches the nearer edge of what is painted.
                val pixels = if (radius.isInfinite() || radius.isNaN()) minOf(painted.width, painted.height) / 2f else radius
                linkedMapOf(
                    "type" to "radial",
                    "stops" to stops,
                    "center" to listOf(x(Packed.x(center), 0.5f), y(Packed.y(center), 0.5f)),
                    "radius" to points(pixels),
                )
            }

            else -> {
                null
            }
        }
    }

    /** The first color of a brush with a list of colors, such as a gradient. */
    fun firstColor(
        brush: Any,
        alpha: Float,
    ): String? {
        @Suppress("UNCHECKED_CAST")
        val first = (reflection.get(brush, "colors") as? List<Color>)?.firstOrNull() ?: return null
        return hex(first, alpha)
    }

    /** A position in pixels: [unspecified] of [extent] for one left unspecified, [extent] for infinity. */
    private fun resolve(
        pixels: Float,
        extent: Float,
        unspecified: Float,
    ): Float =
        when {
            pixels.isNaN() -> unspecified * extent
            pixels == Float.POSITIVE_INFINITY -> extent
            pixels == Float.NEGATIVE_INFINITY -> 0f
            else -> pixels
        }

    private fun stops(
        brush: Any,
        alpha: Float,
    ): List<Map<String, Any?>>? {
        @Suppress("UNCHECKED_CAST")
        val colors = reflection.get(brush, "colors") as? List<Color> ?: return null
        if (colors.size < 2) return null
        @Suppress("UNCHECKED_CAST")
        val offsets = reflection.get(brush, "stops") as? List<Float>
        return colors.mapIndexed { index, color ->
            val offset = offsets?.getOrNull(index) ?: (index.toFloat() / (colors.size - 1))
            linkedMapOf("offset" to round3(offset), "color" to (hex(color, alpha, keepTransparent = true) ?: "#00000000"))
        }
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
        val color =
            when (brush.javaClass.name) {
                SOLID_COLOR -> {
                    (reflection.get(brush, "value") as? Long)?.let { Color(it.toULong()) }
                }

                else -> {
                    @Suppress("UNCHECKED_CAST")
                    (reflection.get(brush, "colors") as? List<Color>)?.firstOrNull()
                }
            } ?: return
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
            style.elevation = points(elevationPixels)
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
        val corners = corners(shape, size, node) ?: return
        corners.radius?.let { style.borderRadius = it }
        style.clipPart = corners.part
    }

    /** The corner radius of a shape in a box of [size]. A shape that is not a rounded rectangle has none. */
    private fun radius(
        shape: Any?,
        size: IntSize,
        node: LayoutInfo,
    ): Any? = corners(shape, size, node)?.radius

    /**
     * A shape that is a rectangle or a rounded rectangle, in a box of [size]: its corner radius,
     * and the part of the box it covers, in pixels, when that is not the whole box.
     */
    private class Corners(
        val radius: Any?,
        val part: Rect?,
    )

    /**
     * Reads [shape] as a rectangle or a rounded rectangle. A shape whose outline is a path counts
     * when the path is one, as with a `GenericShape` that adds a rounded rectangle. Null for any
     * other shape, which is recorded as a plain rectangle.
     */
    private fun corners(
        shape: Any?,
        size: IntSize,
        node: LayoutInfo,
    ): Corners? {
        if (shape !is Shape || shape === RectangleShape) return null
        val outline =
            try {
                shape.createOutline(Size(size.width.toFloat(), size.height.toFloat()), node.layoutDirection, node.density)
            } catch (_: Throwable) {
                return null
            }
        val rect: Rect
        val radii: FloatArray
        when (outline) {
            is Outline.Rectangle -> {
                rect = outline.rect
                radii = FloatArray(4)
            }

            is Outline.Rounded -> {
                val rounded = outline.roundRect
                rect = Rect(rounded.left, rounded.top, rounded.right, rounded.bottom)
                radii =
                    floatArrayOf(
                        rounded.topLeftCornerRadius.x,
                        rounded.topRightCornerRadius.x,
                        rounded.bottomRightCornerRadius.x,
                        rounded.bottomLeftCornerRadius.x,
                    )
            }

            is Outline.Generic -> {
                val read = roundedRect(outline.path) ?: return null
                rect = read.first
                radii = read.second
            }
        }
        // A shape can reach past its box, as the clip of a scrolling view does: only what it
        // leaves of the box counts.
        val shown = rect.intersect(Rect(0f, 0f, size.width.toFloat(), size.height.toFloat()))
        if (shown.width <= 0f || shown.height <= 0f) return null
        val whole = shown.left < EDGE && shown.top < EDGE && shown.right > size.width - EDGE && shown.bottom > size.height - EDGE
        val part = if (whole) null else shown
        val corners = radii.map { points(it) }
        val radius =
            when {
                corners.all { it == 0f } -> null
                corners.all { it == corners[0] } -> corners[0]
                else -> corners
            }
        return Corners(radius, part)
    }

    /**
     * The rectangle and the corner radii (top left, top right, bottom right, bottom left) of a
     * path that is a rectangle or a rounded rectangle: one outline whose straight parts run along
     * the edges of its bounds and whose curves each stay in one corner. Null for any other path.
     */
    private fun roundedRect(path: Path): Pair<Rect, FloatArray>? {
        val bounds = path.getBounds()
        if (bounds.width <= 0f || bounds.height <= 0f) return null
        val centerX = bounds.center.x
        val centerY = bounds.center.y
        val radii = FloatArray(4)
        var moves = 0
        for (segment in path) {
            val p = segment.points
            when (segment.type) {
                PathSegment.Type.Move -> {
                    if (++moves > 1) return null
                }

                PathSegment.Type.Line -> {
                    val vertical =
                        Math.abs(p[2] - p[0]) < EDGE && (Math.abs(p[0] - bounds.left) < EDGE || Math.abs(p[0] - bounds.right) < EDGE)
                    val horizontal =
                        Math.abs(p[3] - p[1]) < EDGE && (Math.abs(p[1] - bounds.top) < EDGE || Math.abs(p[1] - bounds.bottom) < EDGE)
                    if (!vertical && !horizontal) return null
                }

                PathSegment.Type.Quadratic, PathSegment.Type.Conic, PathSegment.Type.Cubic -> {
                    val count = if (segment.type == PathSegment.Type.Cubic) 4 else 3
                    val left = (p[0] + p[2 * count - 2]) / 2f < centerX
                    val top = (p[1] + p[2 * count - 1]) / 2f < centerY
                    val corner = if (top) (if (left) 0 else 1) else (if (left) 3 else 2)
                    for (i in 0 until count) {
                        val x = p[2 * i]
                        val y = p[2 * i + 1]
                        if (if (left) x > centerX + EDGE else x < centerX - EDGE) return null
                        if (if (top) y > centerY + EDGE else y < centerY - EDGE) return null
                        radii[corner] = maxOf(radii[corner], if (left) x - bounds.left else bounds.right - x)
                    }
                }

                else -> {}
            }
        }
        return if (moves == 1) bounds to radii else null
    }

    /** `#rrggbb`, or `#rrggbbaa` when partly transparent. Null for no color, and for a fully transparent one unless asked to keep it. */
    fun hex(
        color: Color,
        alpha: Float,
        keepTransparent: Boolean = false,
    ): String? {
        if (!color.isSpecified) return null
        val srgb = color.convert(ColorSpaces.Srgb)
        val a = Math.round(srgb.alpha * alpha * 255f).coerceIn(0, 255)
        if (a == 0 && !keepTransparent) return null
        val r = Math.round(srgb.red * 255f).coerceIn(0, 255)
        val g = Math.round(srgb.green * 255f).coerceIn(0, 255)
        val b = Math.round(srgb.blue * 255f).coerceIn(0, 255)
        return if (a == 255) String.format("#%02x%02x%02x", r, g, b) else String.format("#%02x%02x%02x%02x", r, g, b, a)
    }

    /** A position in pixels as a fraction of [extent]. Compose uses infinity for "the far edge" and NaN for "not given". */
    private fun fraction(
        pixels: Float,
        extent: Int,
        whenUnspecified: Float,
    ): Float =
        when {
            pixels.isNaN() -> whenUnspecified
            pixels.isInfinite() -> if (pixels > 0) 1f else 0f
            extent <= 0 -> whenUnspecified
            else -> round3(pixels / extent)
        }

    fun points(pixels: Float): Float = Math.round(pixels / density * 10f) / 10f

    private fun round1(value: Float): Float = Math.round(value * 10f) / 10f

    private fun round3(value: Float): Float = Math.round(value * 1000f) / 1000f

    /** Compose packs two floats into one long for offsets and transform origins. */
    private object Packed {
        fun x(value: Long): Float = Float.fromBits((value shr 32).toInt())

        fun y(value: Long): Float = Float.fromBits((value and 0xFFFFFFFFL).toInt())
    }

    /** Receives what a `graphicsLayer { }` block sets. */
    private class LayerProbe(
        override val density: Float,
        override val fontScale: Float,
        override var size: Size,
    ) : GraphicsLayerScope {
        override var scaleX = 1f
        override var scaleY = 1f
        override var alpha = 1f
        override var translationX = 0f
        override var translationY = 0f
        override var shadowElevation = 0f
        override var ambientShadowColor = Color.Black
        override var spotShadowColor = Color.Black
        override var rotationX = 0f
        override var rotationY = 0f
        override var rotationZ = 0f
        override var cameraDistance = 8f
        override var transformOrigin = TransformOrigin.Center
        override var shape: Shape = RectangleShape
        override var clip = false
        override var renderEffect: RenderEffect? = null
        override var blendMode: BlendMode = BlendMode.SrcOver
        override var colorFilter: ColorFilter? = null
        override var compositingStrategy: CompositingStrategy = CompositingStrategy.Auto
    }

    private companion object {
        /** How far apart, in pixels, two edges may be and still count as the same. */
        const val EDGE = 0.75f

        const val BACKGROUND = "androidx.compose.foundation.BackgroundElement"
        const val BORDER = "androidx.compose.foundation.BorderModifierNodeElement"
        const val GRAPHICS_LAYER = "androidx.compose.ui.graphics.GraphicsLayerElement"
        const val BLOCK_GRAPHICS_LAYER = "androidx.compose.ui.graphics.BlockGraphicsLayerElement"
        const val SHADOW = "androidx.compose.ui.draw.ShadowGraphicsLayerElement"
        const val SCROLLING_LAYOUT = "androidx.compose.foundation.ScrollingLayoutElement"
        const val SOLID_COLOR = "androidx.compose.ui.graphics.SolidColor"
        const val LINEAR_GRADIENT = "androidx.compose.ui.graphics.LinearGradient"
        const val RADIAL_GRADIENT = "androidx.compose.ui.graphics.RadialGradient"
    }
}

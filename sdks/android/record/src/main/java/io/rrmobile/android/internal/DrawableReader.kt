package io.rrmobile.android.internal

import android.graphics.Color
import android.graphics.Outline
import android.graphics.Rect
import android.graphics.drawable.ClipDrawable
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.DrawableWrapper
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.LayerDrawable
import android.graphics.drawable.RippleDrawable
import android.graphics.drawable.RotateDrawable
import android.graphics.drawable.ScaleDrawable
import android.graphics.drawable.TransitionDrawable
import java.lang.reflect.Method

/**
 * One thing a drawable draws, in the place it draws it: a rectangle in pixels of the space the
 * drawable's bounds are in, which for a background is the view's own. It is exactly one of a
 * plain box with [style], a drawing with [vector], and a [picture].
 */
internal class Piece(
    val left: Float,
    val top: Float,
    val right: Float,
    val bottom: Float,
) {
    /** The style of a plain box (feature spec 007, rule 11). */
    var style: MutableMap<String, Any?>? = null

    /** A drawing made in code (rule 12). */
    var vector: Map<String, Any?>? = null

    /** A picture, whose pixels are never read (rule 14), unless it is a small vector drawable in one color. */
    var picture = false

    /** The PNG `data:` URL of a picture that is a small vector drawable in one color (feature spec 005, rule 11). */
    var src: String? = null

    val width get() = right - left
    val height get() = bottom - top

    /** The same piece, [dx] and [dy] pixels further right and down. */
    fun moved(
        dx: Float,
        dy: Float,
    ): Piece {
        if (dx == 0f && dy == 0f) return this
        val piece = Piece(left + dx, top + dy, right + dx, bottom + dy)
        piece.style = style
        piece.vector = vector
        piece.picture = picture
        piece.src = src
        return piece
    }
}

/** A drawable that another one draws in its drawing code, with the top left corner of its bounds at [left], [top] of the other's space. */
internal class Inside(
    val drawable: Drawable,
    val left: Float,
    val top: Float,
)

/**
 * Says which drawables [of]'s drawable draws inside itself, in its own drawing code, where the
 * recorder's canvas cannot see them: Android draws a vector drawable without asking the canvas.
 */
internal fun interface InsideDrawables {
    fun of(
        drawable: Drawable,
        out: MutableList<Inside>,
    )
}

/**
 * Reads what a drawable shows, without pixels (feature spec 007, rules 10 to 14).
 *
 * A drawable made of other drawables is opened and read part by part. A picture never draws
 * into the canvas: [icons] draws a copy of a small vector drawable to see whether it is one color
 * (feature spec 005, rules 11 to 13), and every other picture is not drawn at all. Every other
 * drawable draws into the recorder's own canvas, which writes each call down and draws nothing:
 * one plain box becomes style, and anything else a drawing. Main thread only.
 */
internal class DrawableReader(
    private val density: Float,
    private val icons: OneColorPictures? = null,
) {
    private val canvas = RecordingCanvas(PlatformPaths)

    /**
     * The drawables that a library's drawable draws inside itself, such as the icons of a
     * Material chip (rule 10). Set once; dropped when its library is not in the app.
     */
    var inside: InsideDrawables? = null
    private val found = ArrayList<Inside>(2)

    /** The layers the drawable that is being read is one of, when it is. */
    private var around: LayerDrawable? = null
    private val shadowOutline = Outline()
    private val kinds = HashMap<Class<*>, Int>()
    private val wrapped = HashMap<Class<*>, Method?>()

    /**
     * True when the last call of [read] found something that drew and left nothing to record,
     * such as a shape filled by a shader that cannot be read, or a drawable that draws only a
     * bitmap.
     */
    var leftOut = false
        private set

    /**
     * True when the last call of [read] met anything that is not recorded: a picture, a shape
     * filled by a shader that cannot be read, a text, drawing code that failed. What it added
     * may then be less than the drawable shows.
     */
    var incomplete = false
        private set

    /** Whether the drawable being read may hold a picture recorded with its pixels, and how the view draws it. */
    private var inline = false
    private var scaleX = 1f
    private var scaleY = 1f
    private var tint: Any? = null

    /**
     * Adds what [drawable] shows to [out], from back to front. A picture is added only when
     * [pictures] is set: as a background it is left out, and where it is what a view shows it is
     * an empty image (rule 14).
     *
     * With [inline], a vector drawable that is small and drawn in one color is a picture with its
     * PNG, wherever it is (feature spec 005, rules 11 and 16): [inline] is false in a masked view.
     * The view draws the drawable scaled by [scaleX] and [scaleY], which gives its size as drawn,
     * and gives it [tint], where the view says which.
     */
    fun read(
        drawable: Drawable,
        out: MutableList<Piece>,
        pictures: Boolean,
        inline: Boolean = false,
        scaleX: Float = 1f,
        scaleY: Float = 1f,
        tint: Any? = null,
    ) {
        leftOut = false
        incomplete = false
        this.inline = inline && icons?.on == true
        this.scaleX = scaleX
        this.scaleY = scaleY
        this.tint = tint
        try {
            open(drawable, out, pictures, 0)
        } catch (_: Throwable) {
            // A drawable that fails is recorded as far as it was read.
            incomplete = true
        }
        this.tint = null
    }

    private fun open(
        drawable: Drawable,
        out: MutableList<Piece>,
        pictures: Boolean,
        depth: Int,
    ) {
        val bounds = drawable.bounds
        if (bounds.isEmpty) return
        if (depth > MAX_DEPTH) {
            incomplete = true
            return
        }
        val kind = kindOf(drawable)
        if (kind == CHANGES_CHILD && holdsPicture(drawable, 0)) incomplete = true
        when (kind) {
            PICTURE -> {
                // A small vector drawable in one color is recorded with its pixels (feature spec 005, rule 11).
                // Any other picture is never drawn.
                val src = if (inline) icons?.dataUrl(drawable, bounds.width() * scaleX, bounds.height() * scaleY, tint) else null
                if (src != null) {
                    picture(bounds, out).src = src
                } else {
                    incomplete = true
                    if (pictures) picture(bounds, out)
                }
            }

            RIPPLE -> {
                // The layers a ripple shows at rest. Its mask only shapes the ripple, which is not recorded.
                val layers = drawable as RippleDrawable
                for (index in 0 until layers.numberOfLayers) {
                    if (layers.getId(index) == android.R.id.mask) continue
                    layers.getDrawable(index)?.let { open(it, out, pictures, depth + 1) }
                }
            }

            LAYERS -> {
                val layers = drawable as LayerDrawable
                val before = around
                around = layers
                try {
                    for (index in 0 until layers.numberOfLayers) layers.getDrawable(index)?.let { open(it, out, pictures, depth + 1) }
                } finally {
                    around = before
                }
            }

            WRAPPER -> {
                (drawable as DrawableWrapper).drawable?.let { open(it, out, pictures, depth + 1) }
            }

            COMPAT_WRAPPER -> {
                wrappedBy(drawable)?.let { open(it, out, pictures, depth + 1) }
            }

            // A drawable that changes how the one inside it draws, such as a clip, draws itself:
            // unless a picture is inside, which must not draw. Then it is a picture as a whole.
            CHANGES_CHILD -> {
                if (!holdsPicture(drawable, 0)) {
                    draw(drawable, bounds, out, pictures, depth)
                } else if (pictures) {
                    picture(bounds, out)
                }
            }

            else -> {
                // A state list, a level list and the like show one drawable at a time.
                val current = drawable.current
                if (current !== drawable) {
                    open(current, out, pictures, depth + 1)
                } else if (drawable is ColorDrawable && drawable.colorFilter == null) {
                    color(drawable, bounds, out)
                } else if (!reactShadow(drawable, bounds, out)) {
                    draw(drawable, bounds, out, pictures, depth)
                }
            }
        }
    }

    private fun picture(
        bounds: Rect,
        out: MutableList<Piece>,
    ): Piece {
        val piece = Piece(bounds.left.toFloat(), bounds.top.toFloat(), bounds.right.toFloat(), bounds.bottom.toFloat())
        piece.picture = true
        out.add(piece)
        return piece
    }

    /**
     * A blurred box shadow of a React Native view, drawn outside its box (feature spec 010, rule
     * 25). React Native blurs it with a mask filter, which no canvas can read, so the shadow is
     * read from the drawable: a box as large as the view with the shadow and nothing else. A
     * shadow larger than the box all around is a box that much larger, with a border as wide in
     * the shadow's color and the blur outside it. False for any other drawable, and for a shadow
     * with no blur, which is the shape it draws.
     */
    private fun reactShadow(
        drawable: Drawable,
        bounds: Rect,
        out: MutableList<Piece>,
    ): Boolean {
        val shadow = ReactBoxShadows.outset(drawable) ?: return false
        if (shadow.blur <= 0f) return false
        if (Color.alpha(shadow.color) == 0) return true
        val spread = maxOf(0f, shadow.spread)
        val color = PathData.hex(shadow.color)
        val style = LinkedHashMap<String, Any?>()
        val piece: Piece
        if (spread > 0f) {
            val grow = spread * density
            val dx = shadow.offsetX * density
            val dy = shadow.offsetY * density
            piece = Piece(bounds.left - grow + dx, bounds.top - grow + dy, bounds.right + grow + dx, bounds.bottom + grow + dy)
            style["borderWidth"] = round1(spread)
            style["borderColor"] = color
            style["shadow"] = linkedMapOf<String, Any?>("color" to color, "blur" to round1(shadow.blur))
        } else {
            piece = Piece(bounds.left.toFloat(), bounds.top.toFloat(), bounds.right.toFloat(), bounds.bottom.toFloat())
            val map = linkedMapOf<String, Any?>("color" to color)
            if (shadow.offsetX != 0f) map["offsetX"] = round1(shadow.offsetX)
            if (shadow.offsetY != 0f) map["offsetY"] = round1(shadow.offsetY)
            map["blur"] = round1(shadow.blur)
            style["shadow"] = map
        }
        val radius = radiusAround(drawable)
        if (radius > 0f) style["borderRadius"] = round1(radius / density + spread)
        piece.style = style
        out.add(piece)
        return true
    }

    private fun round1(value: Float): Float = Math.round(value * 10f) / 10f

    /**
     * The radius of the corners of the box [shadow] is the shadow of, in pixels: the outline of
     * the layers that hold the shadow says it, or that of the layer that fills the box. 0 when
     * neither does.
     */
    private fun radiusAround(shadow: Drawable): Float {
        val layers = around ?: return 0f
        try {
            shadowOutline.setEmpty()
            layers.getOutline(shadowOutline)
            if (shadowOutline.radius > 0f) return shadowOutline.radius
            for (index in 0 until layers.numberOfLayers) {
                val layer = layers.getDrawable(index) ?: continue
                if (layer === shadow) continue
                shadowOutline.setEmpty()
                layer.getOutline(shadowOutline)
                if (shadowOutline.radius > 0f) return shadowOutline.radius
            }
        } catch (_: Throwable) {
            // A drawable that fails says no radius.
        }
        return 0f
    }

    /** A color drawable is a box of one color. It needs no canvas. */
    private fun color(
        drawable: ColorDrawable,
        bounds: Rect,
        out: MutableList<Piece>,
    ) {
        val color = drawable.color
        if (Color.alpha(color) == 0) return
        val piece = Piece(bounds.left.toFloat(), bounds.top.toFloat(), bounds.right.toFloat(), bounds.bottom.toFloat())
        piece.style = linkedMapOf("backgroundColor" to PathData.hex(color))
        out.add(piece)
    }

    /** Runs the drawing code of [drawable] into the recording canvas (rule 10). */
    private fun draw(
        drawable: Drawable,
        bounds: Rect,
        out: MutableList<Piece>,
        pictures: Boolean,
        depth: Int,
    ) {
        val width = bounds.width()
        val height = bounds.height()
        canvas.reset(density, width, height, bounds.left.toFloat(), bounds.top.toFloat(), tints = true, boxes = true)
        try {
            drawable.draw(canvas)
        } catch (_: Throwable) {
            // Drawing code that fails is skipped (feature spec 007, errors and edge cases).
            incomplete = true
            return
        }
        val piece = Piece(bounds.left.toFloat(), bounds.top.toFloat(), bounds.right.toFloat(), bounds.bottom.toFloat())
        val shapes = canvas.shapes
        val box = if (shapes == null) null else box(drawable, shapes, width.toFloat(), height.toFloat())
        if (box != null) {
            piece.style = box
            out.add(piece)
        } else {
            val drawn = canvas.result()
            if (drawn.leftOut) incomplete = true
            val drawing = drawn.behind
            if (drawing != null) {
                val grown = grown(drawing, drawn.reach, drawn.pathReach, bounds)
                if (grown != null) {
                    out.add(grown)
                } else {
                    piece.vector = drawing
                    out.add(piece)
                }
            } else if (drawn.leftOut) {
                leftOut = true
            }
        }
        insides(drawable, out, pictures, depth)
    }

    /**
     * The piece of a drawing that reaches outside the drawable's bounds, such as React Native's
     * `outline`, grown to hold all of it: the replay draws a drawing inside its box only (feature
     * spec 007, rule 12). Null for a drawing that stays inside.
     */
    private fun grown(
        drawing: Map<String, Any?>,
        reach: Reach?,
        pathReach: Reach?,
        bounds: Rect,
    ): Piece? {
        if (reach == null || pathReach == null) return null
        val width = bounds.width() / density
        val height = bounds.height() / density
        // Only paths that leave the bounds grow it, and then by their outlines too. An outline that
        // only reaches past the bounds by half its width, along a path on them, is cut off there by
        // a view that clips what it holds, as most do.
        if (pathReach.left > -0.01f && pathReach.top > -0.01f && pathReach.right < width + 0.01f &&
            pathReach.bottom < height + 0.01f
        ) {
            return null
        }
        val box = reach.union(Reach(0f, 0f, width, height))
        val piece =
            Piece(
                bounds.left + box.left * density,
                bounds.top + box.top * density,
                bounds.left + box.right * density,
                bounds.top + box.bottom * density,
            )
        piece.vector =
            linkedMapOf<String, Any?>(
                "width" to PathData.round2(box.right - box.left),
                "height" to PathData.round2(box.bottom - box.top),
                "children" to
                    listOf(
                        linkedMapOf(
                            "type" to "group",
                            "transform" to listOf(1f, 0f, 0f, 1f, PathData.round2(-box.left), PathData.round2(-box.top)),
                            "children" to drawing["children"],
                        ),
                    ),
            )
        return piece
    }

    /**
     * Adds what [drawable] drew inside itself where the canvas could not see it, read as any
     * drawable is, each where it was drawn, over what [drawable] drew itself.
     */
    private fun insides(
        drawable: Drawable,
        out: MutableList<Piece>,
        pictures: Boolean,
        depth: Int,
    ) {
        val finder = inside ?: return
        found.clear()
        try {
            finder.of(drawable, found)
        } catch (_: LinkageError) {
            // The library is not in the app, or is a release without these methods.
            inside = null
            return
        } catch (_: Throwable) {
            found.clear()
        }
        if (found.isEmpty()) return
        val each = ArrayList(found)
        found.clear()
        for (item in each) {
            val from = out.size
            open(item.drawable, out, pictures, depth + 1)
            val bounds = item.drawable.bounds
            val dx = item.left - bounds.left
            val dy = item.top - bounds.top
            for (index in from until out.size) out[index] = out[index].moved(dx, dy)
        }
    }

    /**
     * The style of a drawable that drew one plain box (rule 11): one rectangle, rounded rectangle
     * or oval that fills its bounds, with at most one outline along the same edge. Null for any
     * other drawing.
     */
    private fun box(
        drawable: Drawable,
        shapes: List<DrawnShape>,
        width: Float,
        height: Float,
    ): MutableMap<String, Any?>? {
        if (shapes.isEmpty() || shapes.size > 2) return null
        val gradient = drawable as? GradientDrawable
        // A shape drawable with a radius for each corner draws a path. It says itself which shape that is.
        val corners = if (gradient != null && gradient.shape == GradientDrawable.RECTANGLE) cornersOf(gradient) else null
        var fill: DrawnShape? = null
        var stroke: DrawnShape? = null
        for (shape in shapes) {
            if (shape.clipped) return null
            if (shape.kind == DrawnShape.OTHER || (shape.kind == DrawnShape.PATH && corners == null)) return null
            if (shape.fills && !shape.strokes) {
                if (fill != null || stroke != null) return null
                fill = shape
            } else if (shape.strokes && !shape.fills) {
                if (stroke != null) return null
                stroke = shape
            } else {
                return null
            }
        }
        val strokeWidth = stroke?.strokeWidth ?: 0f
        val half = strokeWidth / 2f
        // The fill reaches the edge of the bounds, or the middle of the outline. The outline's outer edge is the edge of the bounds.
        if (fill != null && !fits(fill, width, height, 0f, half)) return null
        if (stroke != null && !fits(stroke, width, height, half, half)) return null
        if (fill != null && stroke != null && kind(fill) != kind(stroke)) return null

        val style = LinkedHashMap<String, Any?>()
        if (fill != null) {
            if (fill.shader) {
                // A shape drawable says itself which colors its shader has. Any other drawable's
                // shader is read where Android lets it be (rules 11 and 43).
                if (gradient != null) {
                    if (!gradient(gradient, width, height, style)) return null
                } else {
                    val read = fill.gradient ?: return null
                    val format = read.format(0f, 0f, width, height, density)
                    if (format != null) style["backgroundGradient"] = format else style["backgroundColor"] = PathData.hex(fill.color)
                }
            } else {
                style["backgroundColor"] = PathData.hex(fill.color)
            }
        }
        if (stroke != null) {
            // An outline has one color: a gradient's first (specs/format/wireframes.md#gradients, rule 3).
            if (stroke.shader && stroke.gradient == null) return null
            style["borderWidth"] = points(strokeWidth)
            style["borderColor"] = PathData.hex(stroke.color)
        }
        val outline = stroke ?: fill ?: return null
        val limit = minOf(width, height) / 2f
        when {
            kind(outline) == DrawnShape.OVAL -> {
                style["borderRadius"] = points(limit)
            }

            outline.kind == DrawnShape.PATH && corners != null -> {
                // The radius of the outer edge: half the outline's width beyond its middle.
                val radii = corners.map { points(minOf(if (it > 0f) it + half else 0f, limit)) }
                if (radii.any { it > 0f }) style["borderRadius"] = if (radii.all { it == radii[0] }) radii[0] else radii
            }

            outline.radius > 0f -> {
                style["borderRadius"] = points(minOf(outline.radius + (if (stroke != null) half else 0f), limit))
            }
        }
        return style
    }

    /** A path that a shape drawable says is a rounded rectangle counts as one. */
    private fun kind(shape: DrawnShape): Int =
        when (shape.kind) {
            DrawnShape.PATH, DrawnShape.RECT -> DrawnShape.ROUND_RECT
            else -> shape.kind
        }

    /** Whether [shape] lies along the edge of the bounds, between [least] and [most] pixels in. */
    private fun fits(
        shape: DrawnShape,
        width: Float,
        height: Float,
        least: Float,
        most: Float,
    ): Boolean {
        val b = shape.bounds
        return b.left >= least - EDGE && b.left <= most + EDGE &&
            b.top >= least - EDGE && b.top <= most + EDGE &&
            width - b.right >= least - EDGE && width - b.right <= most + EDGE &&
            height - b.bottom >= least - EDGE && height - b.bottom <= most + EDGE
    }

    /** The four corner radii of a shape drawable that has one for each corner, in pixels. Null when it has one for all. */
    private fun cornersOf(drawable: GradientDrawable): FloatArray? {
        val radii =
            try {
                drawable.cornerRadii
            } catch (_: Throwable) {
                // Some Android versions throw here when the drawable has no such radii.
                null
            } ?: return null
        if (radii.size < 8) return null
        return floatArrayOf(radii[0], radii[2], radii[4], radii[6])
    }

    /**
     * The gradient a shape drawable is filled with, from what the drawable says about itself
     * (rule 11), which every Android version gives. False for a fill it cannot give.
     */
    private fun gradient(
        drawable: GradientDrawable,
        width: Float,
        height: Float,
        style: MutableMap<String, Any?>,
    ): Boolean {
        val colors = drawable.colors ?: return false
        if (colors.isEmpty()) return false
        val alpha = drawable.alpha / 255f

        fun hex(color: Int): String = PathData.hex(color, Math.round(Color.alpha(color) * alpha).coerceIn(0, 255))
        val type = drawable.gradientType
        // A gradient of any other kind, such as one that sweeps around a point, is its first color.
        if (colors.size < 2 || (type != GradientDrawable.LINEAR_GRADIENT && type != GradientDrawable.RADIAL_GRADIENT)) {
            style["backgroundColor"] = hex(colors[0])
            return true
        }
        val stops = ArrayList<Map<String, Any?>>(colors.size)
        for ((index, color) in colors.withIndex()) {
            // Android keeps the places of the colors to itself. They are spread evenly, except
            // the middle one of three, which a layout puts at the gradient's center.
            var offset = index.toFloat() / (colors.size - 1)
            if (colors.size == 3 &&
                index == 1
            ) {
                offset = if (drawable.gradientCenterX != 0.5f) drawable.gradientCenterX else drawable.gradientCenterY
            }
            stops.add(linkedMapOf("offset" to round3(offset), "color" to hex(color)))
        }
        style["backgroundGradient"] =
            if (type == GradientDrawable.RADIAL_GRADIENT) {
                linkedMapOf(
                    "type" to "radial",
                    "stops" to stops,
                    "center" to listOf(round3(drawable.gradientCenterX), round3(drawable.gradientCenterY)),
                    "radius" to points(drawable.gradientRadius),
                )
            } else {
                val o = drawable.orientation
                // Where Android starts and ends the gradient for each direction, as fractions of the box.
                val from: List<Float>
                val to: List<Float>
                if (o == GradientDrawable.Orientation.TOP_BOTTOM) {
                    from = P00
                    to = P01
                } else if (o == GradientDrawable.Orientation.TR_BL) {
                    from = P10
                    to = P01
                } else if (o == GradientDrawable.Orientation.RIGHT_LEFT) {
                    from = P10
                    to = P00
                } else if (o == GradientDrawable.Orientation.BR_TL) {
                    from = P11
                    to = P00
                } else if (o == GradientDrawable.Orientation.BOTTOM_TOP) {
                    from = P01
                    to = P00
                } else if (o == GradientDrawable.Orientation.BL_TR) {
                    from = P01
                    to = P10
                } else if (o == GradientDrawable.Orientation.LEFT_RIGHT) {
                    from = P00
                    to = P10
                } else {
                    from = P00
                    to = P11
                }
                linkedMapOf("type" to "linear", "stops" to stops, "from" to from, "to" to to)
            }
        return true
    }

    /** What kind of drawable this is, by its class: found once for each class. */
    private fun kindOf(drawable: Drawable): Int =
        kinds.getOrPut(drawable.javaClass) {
            when {
                isPicture(drawable.javaClass) -> PICTURE

                drawable is RippleDrawable -> RIPPLE

                // A transition draws its two layers one over the other, each as far along as it is.
                drawable is TransitionDrawable -> CHANGES_CHILD

                drawable is LayerDrawable -> LAYERS

                drawable is ClipDrawable || drawable is ScaleDrawable || drawable is RotateDrawable -> CHANGES_CHILD

                drawable is DrawableWrapper -> WRAPPER

                named(drawable.javaClass, COMPAT_WRAPPERS) -> COMPAT_WRAPPER

                else -> OTHER
            }
        }

    /** True for a drawable that is a picture, or holds one, so that it is never asked to draw. */
    private fun holdsPicture(
        drawable: Drawable,
        depth: Int,
    ): Boolean {
        if (depth > MAX_DEPTH) return true
        return when (kindOf(drawable)) {
            PICTURE -> {
                true
            }

            RIPPLE, LAYERS -> {
                (drawable as LayerDrawable).let { layers ->
                    (0 until layers.numberOfLayers).any { index -> layers.getDrawable(index)?.let { holdsPicture(it, depth + 1) } == true }
                }
            }

            WRAPPER -> {
                (drawable as DrawableWrapper).drawable?.let { holdsPicture(it, depth + 1) } == true
            }

            COMPAT_WRAPPER -> {
                wrappedBy(drawable)?.let { holdsPicture(it, depth + 1) } == true
            }

            CHANGES_CHILD -> {
                when (drawable) {
                    is LayerDrawable -> {
                        (0 until drawable.numberOfLayers).any { index ->
                            drawable.getDrawable(index)?.let { holdsPicture(it, depth + 1) } == true
                        }
                    }

                    is DrawableWrapper -> {
                        drawable.drawable?.let { holdsPicture(it, depth + 1) } == true
                    }

                    else -> {
                        true
                    }
                }
            }

            else -> {
                val current = drawable.current
                current !== drawable && holdsPicture(current, depth + 1)
            }
        }
    }

    private fun isPicture(type: Class<*>): Boolean = named(type, PICTURES)

    /** True when [type] or a class it extends has one of [names]. */
    private fun named(
        type: Class<*>,
        names: Set<String>,
    ): Boolean {
        var current: Class<*>? = type
        while (current != null && current != Drawable::class.java) {
            if (current.name in names) return true
            current = current.superclass
        }
        return false
    }

    /** The drawable inside one of AndroidX's wrapper drawables, which the app brings: its `getDrawable()`, called by name. */
    private fun wrappedBy(wrapper: Drawable): Drawable? {
        val type = wrapper.javaClass
        val method =
            if (wrapped.containsKey(type)) {
                wrapped[type]
            } else {
                val found =
                    try {
                        type.getMethod("getDrawable")
                    } catch (_: Throwable) {
                        null
                    }
                wrapped[type] = found
                found
            }
        return try {
            method?.invoke(wrapper) as? Drawable
        } catch (_: Throwable) {
            null
        }
    }

    private fun points(pixels: Float): Float = Math.round(pixels / density * 10f) / 10f

    private fun round3(value: Float): Float = Math.round(value * 1000f) / 1000f

    private companion object {
        const val OTHER = 0
        const val PICTURE = 1
        const val RIPPLE = 2
        const val LAYERS = 3
        const val WRAPPER = 4
        const val COMPAT_WRAPPER = 5
        const val CHANGES_CHILD = 6

        const val MAX_DEPTH = 12

        /** How far apart, in pixels, two edges may be and still count as the same. */
        const val EDGE = 0.75f

        val P00 = listOf(0f, 0f)
        val P01 = listOf(0f, 1f)
        val P10 = listOf(1f, 0f)
        val P11 = listOf(1f, 1f)

        /**
         * The drawables that are pictures (rule 14), by class name: some are newer than the oldest
         * Android the recorder runs on, and AndroidX's come with the app. Android gives an app no
         * path of a vector drawable, and drawing one would make it paint itself into a bitmap:
         * only [OneColorPictures] draws one, a copy, into a bitmap of its own.
         */
        val PICTURES =
            setOf(
                "android.graphics.drawable.BitmapDrawable",
                "android.graphics.drawable.NinePatchDrawable",
                "android.graphics.drawable.VectorDrawable",
                "android.graphics.drawable.AnimatedVectorDrawable",
                "android.graphics.drawable.AnimatedImageDrawable",
                "android.graphics.drawable.PictureDrawable",
                "android.graphics.drawable.AdaptiveIconDrawable",
                "androidx.vectordrawable.graphics.drawable.VectorDrawableCompat",
                "androidx.vectordrawable.graphics.drawable.AnimatedVectorDrawableCompat",
            )

        /** AndroidX's own wrapper drawable, which is not the platform's. consumer-rules.pro keeps its name. */
        val COMPAT_WRAPPERS = setOf("androidx.appcompat.graphics.drawable.DrawableWrapperCompat")
    }
}

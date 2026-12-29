package io.rrmobile.android.internal.drawing

import android.graphics.Color
import android.graphics.Rect
import android.graphics.drawable.ColorDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.DrawableWrapper
import android.graphics.drawable.LayerDrawable
import android.graphics.drawable.RippleDrawable
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.Reach
import io.rrmobile.android.internal.RecordingCanvas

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
    longest: Int,
    private val icons: OneColorPictures? = null,
) {
    private val canvas = RecordingCanvas(PlatformPaths, longest)
    private val kinds = DrawableKinds()
    private val boxes = PlainBoxReader(density)
    private val shadows = ReactShadowReader(density)

    /**
     * The drawables that a library's drawable draws inside itself, such as the icons of a
     * Material chip (rule 10). Set once; dropped when its library is not in the app.
     */
    var inside: InsideDrawables? = null
    private val found = ArrayList<Inside>(2)

    /** The layers the drawable that is being read is one of, when it is. */
    private var around: LayerDrawable? = null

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
        if (depth > DrawableKinds.MAX_DEPTH) {
            incomplete = true
            return
        }
        val kind = kinds.kindOf(drawable)
        if (kind == DrawableKinds.CHANGES_CHILD && kinds.holdsPicture(drawable, 0)) incomplete = true
        when (kind) {
            DrawableKinds.PICTURE -> {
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

            DrawableKinds.RIPPLE -> {
                // The layers a ripple shows at rest. Its mask only shapes the ripple, which is not recorded.
                val layers = drawable as RippleDrawable
                for (index in 0 until layers.numberOfLayers) {
                    if (layers.getId(index) == android.R.id.mask) continue
                    layers.getDrawable(index)?.let { open(it, out, pictures, depth + 1) }
                }
            }

            DrawableKinds.LAYERS -> {
                val layers = drawable as LayerDrawable
                val before = around
                around = layers
                try {
                    for (index in 0 until layers.numberOfLayers) layers.getDrawable(index)?.let { open(it, out, pictures, depth + 1) }
                } finally {
                    around = before
                }
            }

            DrawableKinds.WRAPPER -> {
                (drawable as DrawableWrapper).drawable?.let { open(it, out, pictures, depth + 1) }
            }

            DrawableKinds.COMPAT_WRAPPER -> {
                kinds.wrappedBy(drawable)?.let { open(it, out, pictures, depth + 1) }
            }

            // A drawable that changes how the one inside it draws, such as a clip, draws itself:
            // unless a picture is inside, which must not draw. Then it is a picture as a whole.
            DrawableKinds.CHANGES_CHILD -> {
                if (!kinds.holdsPicture(drawable, 0)) {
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
                } else if (!shadows.read(drawable, bounds, around, out)) {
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
        val box = if (shapes == null) null else boxes.box(drawable, shapes, width.toFloat(), height.toFloat())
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
        val startsInside = pathReach.left > -0.01f && pathReach.top > -0.01f
        val endsInside = pathReach.right < width + 0.01f && pathReach.bottom < height + 0.01f
        if (startsInside && endsInside) return null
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
}

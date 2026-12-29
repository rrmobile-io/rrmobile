package io.rrmobile.android.internal.drawing

import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.RectF
import io.rrmobile.android.internal.Drawn
import io.rrmobile.android.internal.DrawnShape
import io.rrmobile.android.internal.PaintGradient
import io.rrmobile.android.internal.PaintGradients
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.Reach
import io.rrmobile.android.internal.views.fills

/**
 * Writes the shapes that [space] is asked to draw, as paths in points, in groups for the
 * transform and the clips in force there.
 */
internal class ShapeWriter(
    private val space: SpaceCanvas,
    /** The option `maxDrawingLength`: more path data than this in all, clips included, leaves the drawing out. */
    private val longest: Int,
) {
    private var behind = ArrayList<Map<String, Any?>>()
    private var over = ArrayList<Map<String, Any?>>()
    private var target = behind
    private var lastKey: String? = null
    private var lastList: MutableList<Map<String, Any?>>? = null
    private var characters = 0

    /**
     * True for the drawing code of an Android view (feature spec 007, rule 29). The canvas then
     * says what a view's canvas says about its clip, the view's own box, and records a point as
     * the dot it is. Off for a Compose drawing, which is recorded as it always was.
     */
    var ofView = false

    /**
     * Whether a paint's color filter is applied to the color that is recorded. A drawable gets its
     * tint as a color filter, so this is on for drawables (feature spec 007, rule 14). It is off
     * for Compose drawings, which leave a color filter out (feature spec 003).
     */
    var tints = false

    /** The shapes of this drawing, when asked for with [reset]. */
    var shapes: ArrayList<DrawnShape>? = null
        private set

    /** The box that the shape being written is, when it is one. */
    private var boxKind = DrawnShape.OTHER
    val boxBounds = RectF()
    private var boxRadius = 0f
    private val values = FloatArray(9)

    /** How far the shapes drawn so far reach. */
    private var reach: Reach? = null
    private var pathReach: Reach? = null

    /** Starts a new drawing. With [boxes] its [shapes] are kept as well. */
    fun reset(boxes: Boolean) {
        behind = ArrayList()
        over = ArrayList()
        target = behind
        lastKey = null
        lastList = null
        characters = 0
        shapes = if (boxes) ArrayList(2) else null
        boxKind = DrawnShape.OTHER
        reach = null
        pathReach = null
    }

    /** From here on the drawing is over the view's content. */
    fun content() {
        target = over
        lastKey = null
    }

    /** The next shape goes into a group of its own. */
    fun startGroup() {
        lastKey = null
    }

    fun result(): Drawn {
        if (characters > longest) return Drawn(null, null, leftOut = true)

        fun drawing(list: List<Map<String, Any?>>) =
            if (list.isEmpty()) {
                null
            } else {
                linkedMapOf<String, Any?>(
                    "width" to PathData.round2(space.width / space.density),
                    "height" to PathData.round2(space.height / space.density),
                    "children" to list,
                )
            }
        return Drawn(drawing(behind), drawing(over), space.leftOut, reach, pathReach)
    }

    /** Notes that the shape about to be written is a box, given in the space of the transform in force. */
    fun box(
        kind: Int,
        left: Float,
        top: Float,
        right: Float,
        bottom: Float,
        radius: Float,
    ) {
        if (shapes == null) return
        boxKind = kind
        boxBounds.set(left, top, right, bottom)
        boxRadius = radius
    }

    fun emit(
        d: String,
        paint: Paint,
        line: Boolean,
        evenOdd: Boolean,
        shapeReach: Reach?,
        dot: Boolean = false,
        unread: (() -> Int?)? = null,
    ) {
        val kind = boxKind
        boxKind = DrawnShape.OTHER
        val style = paint.style
        val fills = dot || (!line && style != Paint.Style.STROKE)
        val strokes = !dot && (line || style != Paint.Style.FILL)
        var color = paint.color
        var gradient: PaintGradient? = null
        val shader = paint.shader
        if (shader != null) {
            // The drawing code of a view may fill a shape with a gradient, which is recorded with
            // its first color (specs/format/wireframes.md#drawings, rule 4) where Android lets the
            // shader be read (feature spec 007, rules 29 and 43). A Compose drawing leaves it out,
            // as it always has.
            gradient = if (tints || ofView) PaintGradients.of(shader) else null
            val first = gradient?.first ?: unread?.invoke()
            if (first == null) {
                space.leftOut = true
                note(kind, fills, strokes, 0, paint, shader = true)
                return
            }
            // The paint's own color is not drawn, but its transparency is.
            color = (first and 0xFFFFFF) or (((first ushr 24) * paint.alpha + 127) / 255 shl 24)
        }
        if (tints) {
            val filter = paint.colorFilter
            if (filter != null) {
                val tinted = Tints.apply(filter, color)
                if (tinted == null) {
                    // A tint that cannot be read: the shape's color is not known.
                    space.leftOut = true
                    return
                }
                color = tinted
                // A tint over a gradient draws it in the tint's color.
                gradient = null
            }
        }
        val opacity = Color.alpha(color) / 255f * space.alpha
        val a = Math.round(opacity * 255f).coerceIn(0, 255)
        if (a == 0) return
        val hex = PathData.hex(color, a)
        // The gradient in the drawing's own space, as see-through as the paint and the layers around it draw it.
        val drawn = gradient?.faded(paint.alpha / 255f * space.alpha)?.mapped(space.matrix)
        note(kind, fills, strokes, (color and 0xFFFFFF) or (a shl 24), paint, shader = gradient != null, gradient = drawn)
        val path = linkedMapOf<String, Any?>("type" to "path", "d" to d)
        if (fills) {
            path["fill"] = hex
            if (evenOdd) path["fillRule"] = "evenodd"
        }
        if (strokes) {
            path["stroke"] = hex
            // A width of 0 is a line one pixel wide.
            val width = if (paint.strokeWidth > 0f) paint.strokeWidth else 1f
            PathData.round2(width / space.density).takeIf { it != 1f }?.let { path["strokeWidth"] = it }
            when (paint.strokeCap) {
                Paint.Cap.ROUND -> {
                    path["lineCap"] = "round"
                }

                Paint.Cap.SQUARE -> {
                    path["lineCap"] = "square"
                }

                else -> {}
            }
            when (paint.strokeJoin) {
                Paint.Join.ROUND -> {
                    path["lineJoin"] = "round"
                }

                Paint.Join.BEVEL -> {
                    path["lineJoin"] = "bevel"
                }

                else -> {}
            }
            if (paint.strokeJoin == Paint.Join.MITER && paint.strokeMiter != 4f) path["miterLimit"] = PathData.round2(paint.strokeMiter)
        }
        if (shapeReach != null && space.clips.isEmpty()) {
            val transform = space.transform()
            // A shape that is only moved reaches as far, moved.
            if (transform == null || onlyMoves(transform)) {
                val dx = transform?.get(4) ?: 0f
                val dy = transform?.get(5) ?: 0f
                val half = if (strokes) (if (paint.strokeWidth > 0f) paint.strokeWidth else 1f) / space.density / 2f else 0f
                val moved =
                    Reach(
                        shapeReach.left + dx - half,
                        shapeReach.top + dy - half,
                        shapeReach.right + dx + half,
                        shapeReach.bottom + dy + half,
                    )
                reach = reach?.union(moved) ?: moved
                val points = Reach(shapeReach.left + dx, shapeReach.top + dy, shapeReach.right + dx, shapeReach.bottom + dy)
                pathReach = pathReach?.union(points) ?: points
            }
        }
        add(path, d.length)
    }

    /** Keeps the shape that was just drawn, in the drawing's own space, for [shapes]. */
    private fun note(
        kind: Int,
        fills: Boolean,
        strokes: Boolean,
        color: Int,
        paint: Paint,
        shader: Boolean,
        gradient: PaintGradient? = null,
    ) {
        val list = shapes ?: return
        var shape = kind
        val bounds = RectF(boxBounds)
        var radius = boxRadius
        var strokeWidth = if (strokes) (if (paint.strokeWidth > 0f) paint.strokeWidth else 1f) else 0f
        if (shape != DrawnShape.OTHER && !space.matrix.isIdentity) {
            space.matrix.getValues(values)
            // A box stays one only under a move and a scale.
            val skewed = values[Matrix.MSKEW_X] != 0f || values[Matrix.MSKEW_Y] != 0f
            val inPerspective = values[Matrix.MPERSP_0] != 0f || values[Matrix.MPERSP_1] != 0f
            if (skewed || inPerspective) {
                shape = DrawnShape.OTHER
            } else {
                space.matrix.mapRect(bounds)
                val sx = Math.abs(values[Matrix.MSCALE_X])
                val sy = Math.abs(values[Matrix.MSCALE_Y])
                if (radius > 0f && Math.abs(sx - sy) > 0.001f) shape = DrawnShape.OTHER
                radius *= sx
                strokeWidth *= sx
            }
        }
        // Both at once is a box that is filled and outlined in one color: its outline reaches past it.
        if (fills && strokes) shape = DrawnShape.OTHER
        list.add(DrawnShape(shape, bounds, radius, fills, strokes, color, strokeWidth, space.clips.isNotEmpty(), shader, gradient))
    }

    /** Puts [path] into the groups for the space.clips and transform in force, reusing the last ones when they are the same. */
    private fun add(
        path: Map<String, Any?>,
        length: Int,
    ) {
        val transform = space.transform()
        val key =
            if (space.clips.isEmpty() &&
                transform == null
            ) {
                ""
            } else {
                space.clips.joinToString("|") + "#" + (transform?.joinToString(",") ?: "")
            }
        val list =
            if (key == lastKey && lastList != null) {
                lastList!!
            } else {
                var into: MutableList<Map<String, Any?>> = target
                for (clip in space.clips) {
                    val children = ArrayList<Map<String, Any?>>()
                    into.add(linkedMapOf("type" to "group", "clip" to clip, "children" to children))
                    characters += clip.length
                    into = children
                }
                if (transform != null) {
                    val children = ArrayList<Map<String, Any?>>()
                    into.add(linkedMapOf("type" to "group", "transform" to transform, "children" to children))
                    into = children
                }
                lastKey = key
                lastList = into
                into
            }
        list.add(path)
        characters += length
    }

    private fun onlyMoves(transform: List<Float>) = transform[0] == 1f && transform[1] == 0f && transform[2] == 0f && transform[3] == 1f
}

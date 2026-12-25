package io.rrmobile.android.internal.views

import android.graphics.Color
import android.graphics.RectF
import android.view.View
import android.widget.ImageView
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.round1
import io.rrmobile.android.internal.widgets.MaterialShapes

/** The shapes Material's views cut what they show to (feature spec 007, rule 9). */
internal class ShapeCutter(
    private val reading: ViewReading,
) {
    /**
     * Cuts what a Material view cuts to its shape (rule 9): a `ShapeableImageView` everything it
     * shows, inside its padding, and a carousel's `MaskableFrameLayout` its children, numbered
     * [from] to [to] in [shown], to the mask that moves as the carousel scrolls. The shape is a
     * `view` with `clip` and the radius of each corner, which holds them; a corner that is cut
     * rather than rounded is recorded rounded. The outline a `ShapeableImageView` draws along its
     * shape is a `view` over it, as wide as the outline and centered on the shape's edge.
     */
    fun shape(
        view: View,
        shown: MutableList<Wireframe>,
        from: Int,
        to: Int,
    ) {
        val box = RectF()
        val image = view is ImageView
        var first = from
        var last = to
        val corners: FloatArray
        try {
            if (image) {
                box
                    .set(
                        view.paddingLeft.toFloat(),
                        view.paddingTop.toFloat(),
                        (view.width - view.paddingRight).toFloat(),
                        (view.height - view.paddingBottom).toFloat(),
                    )
                first = 0
                last = shown.size
            } else if (!MaterialShapes.mask(view, box)) {
                return
            }
            if (box.width() <= 0f || box.height() <= 0f) return
            corners = MaterialShapes.corners(view, box)
        } catch (_: Throwable) {
            // A release of Material without these: the view is recorded as before.
            return
        }
        val limit = minOf(box.width(), box.height()) / 2f
        val radii = corners.map { reading.points(minOf(it, limit)) }
        val holder = reading.part(view, ViewSlots.SHAPE, Wireframe.TYPE_VIEW, box.left, box.top, box.right, box.bottom)
        holder.ownerIdentifier = null
        val style = styleOf(holder)
        style["clip"] = true
        if (radii.any { it > 0f }) style["borderRadius"] = if (radii.all { it == radii[0] }) radii[0] else radii
        for (index in first until last) {
            val child = shown.removeAt(first)
            child.x = round1(child.x - holder.x)
            child.y = round1(child.y - holder.y)
            holder.add(child)
        }
        shown.add(first, holder)
        if (!image) return
        val width =
            try {
                MaterialShapes.strokeWidth(view)
            } catch (_: Throwable) {
                0f
            }
        val color = if (width > 0f) MaterialShapes.strokeColor(view) else 0
        if (width <= 0f || Color.alpha(color) == 0) return
        val half = width / 2f
        val stroke =
            reading
                .part(
                    view,
                    ViewSlots.SHAPE_STROKE,
                    Wireframe.TYPE_VIEW,
                    box.left - half,
                    box.top - half,
                    box.right + half,
                    box.bottom + half,
                )
        stroke.ownerIdentifier = null
        val look = styleOf(stroke)
        look["borderWidth"] = reading.points(width)
        look["borderColor"] = PathData.hex(color)
        val outer = corners.map { reading.points(if (it > 0f) minOf(it, limit) + half else 0f) }
        if (outer.any { it > 0f }) look["borderRadius"] = if (outer.all { it == outer[0] }) outer[0] else outer
        shown.add(first + 1, stroke)
    }
}

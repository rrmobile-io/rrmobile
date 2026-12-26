package io.rrmobile.android.internal.drawing

import android.graphics.Color
import android.graphics.Outline
import android.graphics.Rect
import android.graphics.drawable.Drawable
import android.graphics.drawable.LayerDrawable
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.react.ReactBoxShadows
import io.rrmobile.android.internal.round1

/** Reads the blurred box shadows of React Native's views (feature spec 010, rule 25). */
internal class ReactShadowReader(
    private val density: Float,
) {
    private val shadowOutline = Outline()

    /**
     * A blurred box shadow of a React Native view, drawn outside its box (feature spec 010, rule
     * 25). React Native blurs it with a mask filter, which no canvas can read, so the shadow is
     * read from the drawable: a box as large as the view with the shadow and nothing else. A
     * shadow larger than the box all around is a box that much larger, with a border as wide in
     * the shadow's color and the blur outside it. False for any other drawable, and for a shadow
     * with no blur, which is the shape it draws. [around] holds the layers the drawable is one of,
     * when it is.
     */
    fun read(
        drawable: Drawable,
        bounds: Rect,
        around: LayerDrawable?,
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
        val radius = radiusAround(drawable, around)
        if (radius > 0f) style["borderRadius"] = round1(radius / density + spread)
        piece.style = style
        out.add(piece)
        return true
    }

    /**
     * The radius of the corners of the box [shadow] is the shadow of, in pixels: the outline of
     * the layers that hold the shadow says it, or that of the layer that fills the box. 0 when
     * neither does.
     */
    private fun radiusAround(
        shadow: Drawable,
        around: LayerDrawable?,
    ): Float {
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
}

package io.rrmobile.android.internal.views

import android.graphics.Color
import android.graphics.Outline
import android.graphics.Rect
import android.os.Build
import android.view.View
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.round1
import io.rrmobile.android.internal.round2
import io.rrmobile.android.internal.round3
import io.rrmobile.android.internal.toPoints

/** Reads how a view is faded, turned, raised and cut off by its outline (feature spec 007, rules 8 and 9). */
internal class ViewLook(
    private val density: Float,
) {
    private val outline = Outline()
    private val outlineRect = Rect()

    /** How the view is faded and turned (rule 8). A move is in its position already. */
    fun look(
        view: View,
        alpha: Float,
        wireframe: Wireframe,
    ) {
        if (alpha < 1f) styleOf(wireframe)["opacity"] = round2(alpha)
        val rotation = view.rotation
        val scaleX = view.scaleX
        val scaleY = view.scaleY
        if (rotation == 0f && scaleX == 1f && scaleY == 1f) return
        val transform = LinkedHashMap<String, Any?>()
        if (rotation != 0f) transform["rotation"] = round1(rotation)
        if (scaleX != 1f) transform["scaleX"] = round3(scaleX)
        if (scaleY != 1f) transform["scaleY"] = round3(scaleY)
        // The pivot, as fractions of the box. The middle is the format's default.
        val originX = round3(view.pivotX / view.width)
        val originY = round3(view.pivotY / view.height)
        if (originX != 0.5f) transform["originX"] = originX
        if (originY != 0.5f) transform["originY"] = originY
        styleOf(wireframe)["transform"] = transform
    }

    /**
     * What the view's outline says (rules 8 and 9): a view that is raised has `elevation` when
     * its outline casts a shadow, and a view that clips to its outline has `clip`, with the
     * outline's corner radius. [layers] are the wireframes of its background.
     */
    fun outline(
        view: View,
        wireframe: Wireframe,
        layers: List<Wireframe>,
    ) {
        val raised = view.elevation + view.translationZ
        val clips = view.clipToOutline
        if (raised <= 0f && !clips) return
        val provider = view.outlineProvider ?: return
        outline.setEmpty()
        outline.alpha = 1f
        try {
            provider.getOutline(view, outline)
        } catch (_: Throwable) {
            return
        }
        if (outline.isEmpty) return
        val rect = outline.getRect(outlineRect)
        if (clips && outline.canClip()) {
            val style = styleOf(wireframe)
            style["clip"] = true
            val radius = outline.radius
            if (rect && radius > 0f &&
                !style.containsKey("borderRadius")
            ) {
                style["borderRadius"] = points(minOf(radius, minOf(outlineRect.width(), outlineRect.height()) / 2f))
            }
        }
        // A view whose shadow colors are both transparent, as Material's search bar has them, casts no shadow.
        val casts =
            Build.VERSION.SDK_INT < 28 || Color.alpha(view.outlineAmbientShadowColor) != 0 || Color.alpha(view.outlineSpotShadowColor) != 0
        if (raised > 0f && outline.alpha > 0f && casts) {
            // The shadow follows the outline. When that is the box of a layer of the background,
            // such as a button's shape inside its inset, the layer is what is raised.
            var target = wireframe
            val fromStart = outlineRect.left == 0 && outlineRect.top == 0
            val toEnd = outlineRect.right == view.width && outlineRect.bottom == view.height
            if (rect && !(fromStart && toEnd)) {
                for (layer in layers) {
                    if (layer.type == Wireframe.TYPE_VIEW &&
                        fills(
                            layer.box,
                            outlineRect.left.toFloat(),
                            outlineRect.top.toFloat(),
                            outlineRect.right.toFloat(),
                            outlineRect.bottom.toFloat(),
                        )
                    ) {
                        target = layer
                        break
                    }
                }
            }
            styleOf(target)["elevation"] = points(raised)
        }
    }

    /**
     * The radius of the corners a React Native view group's background gives its outline, where
     * the view clips what it holds, though the background draws nothing (feature spec 010, rule 17).
     * Null when its corners are square, or not all the same.
     */
    fun backgroundRadius(view: View): Float? {
        val background = view.background ?: return null
        outline.setEmpty()
        try {
            background.getOutline(outline)
        } catch (_: Throwable) {
            return null
        }
        if (outline.isEmpty || !outline.getRect(outlineRect)) return null
        val radius = outline.radius
        if (radius <= 0f) return null
        return points(minOf(radius, minOf(outlineRect.width(), outlineRect.height()) / 2f))
    }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)
}

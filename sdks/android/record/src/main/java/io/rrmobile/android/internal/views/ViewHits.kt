package io.rrmobile.android.internal.views

import android.graphics.Matrix
import android.view.View
import io.rrmobile.android.internal.ComposeDoor
import io.rrmobile.android.internal.ViewPart
import io.rrmobile.android.internal.Wireframe

/** Tells which recorded boxes a touch lies in. [compose] answers for the boxes of a Compose tree. */
internal class ViewHits(
    private val compose: ComposeDoor?,
) {
    private val matrix = Matrix()
    private val inverse = Matrix()
    private val point = FloatArray(2)

    /**
     * Whether the point ([x], [y]), in pixels of the window, lies in [box], the [Wireframe.box]
     * of a wireframe of the last reading. False for a view that has left the screen since.
     */
    fun contains(
        box: Any?,
        x: Float,
        y: Float,
    ): Boolean =
        when (box) {
            null -> {
                false
            }

            is View -> {
                local(box, x, y) && point[0] >= 0f && point[1] >= 0f && point[0] < box.width && point[1] < box.height
            }

            is ViewPart -> {
                local(box.view, x, y) && point[0] >= box.left && point[1] >= box.top && point[0] < box.right &&
                    point[1] < box.bottom
            }

            else -> {
                compose?.contains(box, x, y) == true
            }
        }

    /** Puts the point of the window into [point], measured in [view]'s own box. False when it cannot be. */
    private fun local(
        view: View,
        x: Float,
        y: Float,
    ): Boolean {
        if (!view.isAttachedToWindow) return false
        // From the view out to the window: each view's own transform, then its place in the view around it.
        matrix.reset()
        var current = view
        while (true) {
            val own = current.matrix
            if (!own.isIdentity) matrix.postConcat(own)
            val parent = current.parent as? View ?: break
            matrix.postTranslate((current.left - parent.scrollX).toFloat(), (current.top - parent.scrollY).toFloat())
            current = parent
        }
        if (!matrix.invert(inverse)) return false
        point[0] = x
        point[1] = y
        inverse.mapPoints(point)
        return true
    }
}

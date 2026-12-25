package io.rrmobile.android.internal.views

import io.rrmobile.android.internal.ViewPart
import io.rrmobile.android.internal.Wireframe

/** How far apart, in pixels, two edges may be and still count as the same. */
internal const val EDGE = 0.75f

/** True when [box], the box of a part, is the rectangle given, in the view's pixels. */
internal fun fills(
    box: Any?,
    left: Float,
    top: Float,
    right: Float,
    bottom: Float,
): Boolean {
    val part = box as? ViewPart ?: return false
    return Math.abs(part.left - left) <= EDGE && Math.abs(part.top - top) <= EDGE && Math.abs(part.right - right) <= EDGE &&
        Math.abs(part.bottom - bottom) <= EDGE
}

/** The style of [wireframe], made when it has none yet. */
internal fun styleOf(wireframe: Wireframe): MutableMap<String, Any?> =
    wireframe.style ?: LinkedHashMap<String, Any?>().also { wireframe.style = it }

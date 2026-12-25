package io.rrmobile.android.compose.internal.boxes

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import kotlin.math.abs

/** The box directly inside [box], or [box] itself when it is the node's innermost one. */
internal fun inside(
    box: LayoutCoordinates,
    node: LayoutInfo,
): LayoutCoordinates {
    var current = node.coordinates
    if (current === box) return box
    while (true) {
        val up = current.parentCoordinates ?: return box
        if (up === box) return current
        current = up
    }
}

/** True when [inner] has the size of [outer] and sits exactly on it. */
internal fun sameBox(
    outerFrame: LayoutCoordinates,
    outer: LayoutCoordinates,
    inner: LayoutCoordinates,
): Boolean {
    if (outer === inner) return true
    if (outer.size != inner.size) return false
    val offset = outerFrame.localPositionOf(inner, Offset.Zero)
    return Math.abs(offset.x) < 0.5f && Math.abs(offset.y) < 0.5f
}

/**
 * The coordinates of a node's outermost modifier. `node.coordinates` is the innermost box;
 * each step up is one layout modifier further out, until the parent node's own box.
 */
internal fun outermost(
    node: LayoutInfo,
    parent: LayoutInfo?,
): LayoutCoordinates {
    val parentInner = parent?.coordinates
    var current = node.coordinates
    while (true) {
        val up = current.parentCoordinates ?: return current
        if (up === parentInner) return current
        current = up
    }
}

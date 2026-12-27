package io.rrmobile.kmp.compose.internal

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.positionOnScreen
import io.rrmobile.kmp.compose.internal.boxes.Box
import io.rrmobile.kmp.internal.Wireframe

/** A placeholder with [label], or with none a view with nothing inside it, at the box of the node. */
internal fun ReadState.placeholder(
    info: LayoutInfo,
    box: LayoutCoordinates,
    parent: LayoutCoordinates?,
    label: String?,
): Wireframe {
    val wireframe = Wireframe(id(info, 0), if (label == null) "view" else "placeholder")
    val at = if (parent == null) Offset.Zero else tree.offset(box, parent)
    wireframe.x = (at.x / scale).toDouble()
    wireframe.y = (at.y / scale).toDouble()
    wireframe.width = (box.size.width / scale).toDouble()
    wireframe.height = (box.size.height / scale).toDouble()
    if (label != null) wireframe.props["label"] = label
    return wireframe
}

internal fun ReadState.place(
    wireframe: Wireframe,
    box: Box,
    within: LayoutCoordinates?,
) {
    val at = if (within == null) Offset.Zero else tree.offset(box.coordinates, within)
    wireframe.x = ((at.x + box.moveX) / scale).toDouble()
    wireframe.y = ((at.y + box.moveY) / scale).toDouble()
    wireframe.width = (box.coordinates.size.width / scale).toDouble()
    wireframe.height = (box.coordinates.size.height / scale).toDouble()
}

/**
 * Moves [wireframe] in to [part] of its box, in pixels: the part its clip leaves. What it holds
 * stays where it is on the screen.
 */
internal fun ReadState.cutTo(
    wireframe: Wireframe,
    part: Rect,
) {
    val left = (part.left / scale).toDouble()
    val top = (part.top / scale).toDouble()
    wireframe.x += left
    wireframe.y += top
    wireframe.width = (part.width / scale).toDouble()
    wireframe.height = (part.height / scale).toDouble()
    for (child in wireframe.children) {
        child.x -= left
        child.y -= top
    }
}

internal fun screenPosition(info: LayoutInfo): Offset? =
    try {
        info.coordinates.positionOnScreen().takeIf { it.isSpecified }
    } catch (_: Throwable) {
        null
    }

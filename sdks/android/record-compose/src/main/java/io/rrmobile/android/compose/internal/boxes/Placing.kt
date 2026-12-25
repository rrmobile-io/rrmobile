package io.rrmobile.android.compose.internal.boxes

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.LayoutCoordinates
import io.rrmobile.android.compose.internal.round1
import io.rrmobile.android.compose.internal.toPoints
import io.rrmobile.android.internal.Wireframe

/** Makes wireframes in their place: where a box is in the wireframe around it, in points. */
internal class Placing(
    private val density: Float,
) {
    fun place(
        id: Int,
        type: String,
        frame: LayoutCoordinates?,
        box: LayoutCoordinates,
        rootX: Float,
        rootY: Float,
    ): Wireframe {
        val x: Float
        val y: Float
        if (frame == null) {
            x = rootX
            y = rootY
        } else {
            val position = frame.localPositionOf(box, Offset.Zero)
            x = position.x
            y = position.y
        }
        val wireframe = Wireframe(id, type, points(x), points(y), points(box.size.width), points(box.size.height))
        wireframe.box = box
        return wireframe
    }

    /**
     * Moves [wireframe] in to [part] of its box, in pixels: the part its clip leaves, such as the
     * part of a Material carousel item that shows. What it holds stays where it is on the screen.
     */
    fun cutTo(
        wireframe: Wireframe,
        part: Rect,
    ) {
        val dx = part.left / density
        val dy = part.top / density
        wireframe.x = round1(wireframe.x + dx)
        wireframe.y = round1(wireframe.y + dy)
        wireframe.width = points(part.width)
        wireframe.height = points(part.height)
        for (child in wireframe.children ?: return) {
            child.x = round1(child.x - dx)
            child.y = round1(child.y - dy)
        }
    }

    fun points(pixels: Int): Float = points(pixels.toFloat())

    /** Pixels to points, rounded to one decimal place. */
    fun points(pixels: Float): Float = toPoints(pixels, density)
}

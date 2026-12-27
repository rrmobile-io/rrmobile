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
    ): Wireframe = Wireframe(id, type, 0f, 0f, 0f, 0f).also { put(it, frame, box, rootX, rootY) }

    /** Gives [wireframe] the place and the size of [box]. */
    fun put(
        wireframe: Wireframe,
        frame: LayoutCoordinates?,
        box: LayoutCoordinates,
        rootX: Float = 0f,
        rootY: Float = 0f,
    ) {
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
        wireframe.x = points(x)
        wireframe.y = points(y)
        wireframe.width = points(box.size.width)
        wireframe.height = points(box.size.height)
        wireframe.box = box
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

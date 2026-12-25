package io.rrmobile.android.compose.internal.drawing

import androidx.compose.ui.layout.LayoutCoordinates

/** One piece of drawing code: a drawing modifier, or a library's drawing node, and the box it draws in. */
internal class DrawingCode(
    val index: Int,
    val code: Any,
    val coordinates: LayoutCoordinates,
)

/** What the drawing modifiers of one view drew, in the order they draw. */
internal class Drawings(
    val box: LayoutCoordinates,
    val behind: List<Pair<Int, PlacedDrawing>>,
    val over: List<Pair<Int, PlacedDrawing>>,
    val leftOut: Boolean,
) {
    val isEmpty get() = behind.isEmpty() && over.isEmpty()

    /** True while the boxes it was drawn in are still on the screen, so it can be placed again. */
    fun attached(): Boolean = box.isAttached && behind.all { it.second.box.isAttached } && over.all { it.second.box.isAttached }

    /** All of it as one drawing, for a view with no children that draws in one box. Null when it cannot be. */
    fun asLeaf(): Map<String, Any?>? {
        if (isEmpty) return null
        val all = behind + over
        if (all.any { it.second.box !== box }) return null
        val children = ArrayList<Any?>()
        for ((_, placed) in all) children.addAll(placed.drawing["children"] as List<*>)
        return linkedMapOf(
            "width" to all[0].second.drawing["width"],
            "height" to all[0].second.drawing["height"],
            "children" to children,
        )
    }
}

/** A drawing made in code, and the box it was drawn in. */
internal class PlacedDrawing(
    val box: LayoutCoordinates,
    val drawing: Map<String, Any?>,
)

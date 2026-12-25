package io.rrmobile.android.compose.internal.drawing

import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import io.rrmobile.android.compose.internal.boxes.Placing
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.Reflection
import io.rrmobile.android.internal.Wireframe

/** Runs the drawing code of a view, and keeps what a progress indicator drew for as long as it keeps its frame. */
internal class NodeDrawings(
    private val ids: IdRegistry,
    private val placing: Placing,
    private val drawings: DrawingReader,
    private val reflection: Reflection,
) {
    /** What a view inside a progress indicator drew when it was last read, kept for its still frames. */
    private class Before(
        val drawings: Drawings?,
        var seen: Int,
    )

    /** Emptied of the views a reading did not reach, in [end]. */
    private val drawnBefore = HashMap<Any, Before>()

    /** How many readings this one has seen. */
    private var walks = 0

    fun begin() {
        walks++
    }

    fun end() {
        drawnBefore.values.removeAll { it.seen != walks }
    }

    /**
     * What [node] draws in code: what [code], the drawing code among its [modifiers], draws. In a
     * [progress] indicator that [keeps] its frame it is what the view drew when it was last read.
     */
    fun of(
        node: LayoutInfo,
        modifiers: List<ModifierInfo>,
        code: ArrayList<DrawingCode>?,
        progress: Boolean,
        keeps: Boolean,
    ): Drawings? {
        val before = if (keeps) drawnBefore[node]?.takeIf { it.drawings?.attached() != false } else null
        if (before != null) {
            before.seen = walks
            return before.drawings
        }
        val all = if (progress) withLibraryDrawings(node, modifiers, code) else code
        val read = all?.let { readDrawings(it, node) }
        if (progress) drawnBefore[node] = Before(read, walks)
        return read
    }

    /**
     * Inside a progress indicator a library's own drawing node is drawing code too: Material
     * draws its wavy indicators that way. Compose keeps one node for each modifier, in order.
     */
    private fun withLibraryDrawings(
        node: LayoutInfo,
        modifiers: List<ModifierInfo>,
        code: ArrayList<DrawingCode>?,
    ): ArrayList<DrawingCode>? {
        var all = code
        val chain = nodesOf(node)
        if (chain.size == modifiers.size) {
            for ((index, info) in modifiers.withIndex()) {
                val library = drawings.libraryDrawing(info.modifier, chain[index]) ?: continue
                (all ?: ArrayList<DrawingCode>().also { all = it }).add(DrawingCode(index, library, info.coordinates))
            }
            all?.sortBy { it.index }
        }
        return all
    }

    /** The modifier nodes of [node], from the outside in: one for each of its modifiers, in the same order. */
    private fun nodesOf(node: LayoutInfo): List<Any> {
        val chain = reflection.get(node, "nodes") ?: return emptyList()
        val tail = reflection.get(chain, "tail") ?: return emptyList()
        val list = ArrayList<Any>()
        var current = reflection.get(chain, "head")
        while (current != null && current !== tail) {
            list.add(current)
            current = reflection.get(current, "child")
        }
        return list
    }

    /**
     * Runs the drawing code of [code] on [node]. What an outer modifier draws before its content
     * comes first and what it draws after comes last, so the inner ones draw in between.
     */
    private fun readDrawings(
        code: List<DrawingCode>,
        node: LayoutInfo,
    ): Drawings {
        val behind = ArrayList<Pair<Int, PlacedDrawing>>()
        val over = ArrayList<Pair<Int, PlacedDrawing>>()
        var leftOut = false
        for ((index, info) in code.withIndex()) {
            val drawn = drawings.read(info.code, info.coordinates.size, node.density, node.layoutDirection) ?: continue
            if (drawn.leftOut) leftOut = true
            drawn.behind?.let { behind.add(index * 2 to PlacedDrawing(info.coordinates, it)) }
            drawn.over?.let { over.add(0, index * 2 + 1 to PlacedDrawing(info.coordinates, it)) }
        }
        return Drawings(code[0].coordinates, behind, over, leftOut)
    }

    /** An image that holds one drawing made in code, placed in the box it was drawn in. */
    fun drawingImage(
        node: LayoutInfo,
        index: Int,
        frame: LayoutCoordinates,
        placed: PlacedDrawing,
    ): Wireframe {
        val image = placing.place(ids.drawing(node, index), Wireframe.TYPE_IMAGE, frame, placed.box, 0f, 0f)
        image.put("vector", placed.drawing)
        image.drawn = true
        return image
    }
}

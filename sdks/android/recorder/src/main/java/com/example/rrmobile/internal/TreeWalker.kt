package com.example.rrmobile.internal

import android.view.View
import android.view.ViewGroup
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull

/**
 * Reads the app's windows into a tree of wireframes. Runs on the main thread,
 * because Compose may only be read there, and returns plain objects that any
 * thread can use.
 */
internal class TreeWalker(private val ids: IdRegistry, private val density: Float) {
    private val location = IntArray(2)

    /** [main] is the window whose size is the size of the root wireframe. */
    fun walk(windows: List<View>, main: View): Wireframe {
        main.getLocationOnScreen(location)
        val originX = location[0]
        val originY = location[1]
        val root = Wireframe(IdRegistry.ROOT_ID, Wireframe.TYPE_ROOT, 0f, 0f, points(main.width), points(main.height))
        for (window in windows) {
            window.getLocationOnScreen(location)
            val windowX = location[0]
            val windowY = location[1]
            val wireframe = Wireframe(
                ids.of(window),
                Wireframe.TYPE_VIEW,
                points(windowX - originX),
                points(windowY - originY),
                points(window.width),
                points(window.height),
            )
            addComposeRoots(window, wireframe, windowX, windowY)
            root.add(wireframe)
        }
        return root
    }

    /**
     * Finds the Compose trees inside an Android view. Android views themselves
     * are not recorded in v1 (decision 0008), so only Compose content appears.
     */
    private fun addComposeRoots(view: View, into: Wireframe, windowX: Int, windowY: Int) {
        if (view.visibility != View.VISIBLE) return
        if (ComposeInternals.isComposeRoot(view)) {
            view.getLocationOnScreen(location)
            val x = (location[0] - windowX).toFloat()
            val y = (location[1] - windowY).toFloat()
            node(ComposeInternals.rootOf(view), null, null, x, y)?.let(into::add)
            return
        }
        if (view is ViewGroup) {
            for (i in 0 until view.childCount) addComposeRoots(view.getChildAt(i), into, windowX, windowY)
        }
    }

    /**
     * [rootX] and [rootY] place a tree's root node. Every other node is placed inside
     * [parentBox], the box its parent was recorded with.
     */
    private fun node(node: LayoutInfo, parent: LayoutInfo?, parentBox: LayoutCoordinates?, rootX: Float, rootY: Float): Wireframe? {
        if (!node.isAttached || !node.isPlaced || node.isDeactivated) return null
        val semantics = ComposeInternals.semanticsOf(node)
        val text = semantics?.getOrNull(SemanticsProperties.Text)?.joinToString("\n") { it.text }
        // One layout node has several boxes: `padding(16.dp)` makes the outside of the node
        // larger than what is drawn inside it. A text is recorded with the box it was laid out
        // in, the innermost one. A view is recorded with its outermost box, padding included.
        val box = if (text != null) node.coordinates else outermost(node, parent)
        val x: Float
        val y: Float
        if (parentBox == null) {
            x = rootX
            y = rootY
        } else {
            val position = parentBox.localPositionOf(box, Offset.Zero)
            x = position.x
            y = position.y
        }
        val wireframe = Wireframe(
            ids.of(node),
            if (text != null) Wireframe.TYPE_TEXT else Wireframe.TYPE_VIEW,
            points(x),
            points(y),
            points(box.size.width),
            points(box.size.height),
        )
        wireframe.text = text
        wireframe.identifier = semantics?.getOrNull(SemanticsProperties.TestTag)
        // A text wireframe has no children.
        if (text == null) {
            val children = ArrayList<LayoutInfo>()
            ComposeInternals.childrenOf(node, children)
            for (child in children) node(child, node, box, 0f, 0f)?.let(wireframe::add)
        }
        return wireframe
    }

    /**
     * The coordinates of a node's outermost modifier. `node.coordinates` is the innermost box;
     * each step up is one layout modifier further out, until the parent node's own box.
     */
    private fun outermost(node: LayoutInfo, parent: LayoutInfo?): LayoutCoordinates {
        val parentInner = parent?.coordinates
        var current = node.coordinates
        while (true) {
            val up = current.parentCoordinates ?: return current
            if (up === parentInner) return current
            current = up
        }
    }

    private fun points(pixels: Int): Float = points(pixels.toFloat())

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = Math.round(pixels / density * 10f) / 10f
}

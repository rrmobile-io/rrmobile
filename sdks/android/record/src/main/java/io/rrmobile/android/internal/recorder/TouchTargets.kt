package io.rrmobile.android.internal.recorder

import android.app.Application
import android.view.View
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.TreeWalker
import io.rrmobile.android.internal.Wireframe

/** Finds the wireframe under a touch, in the tree of the last reading. Main thread only. */
internal class TouchTargets(
    private val application: Application,
    private val ids: IdRegistry,
) {
    /** The walk of the last reading, and the tree it read. */
    var walker: TreeWalker? = null
    var tree: Wireframe? = null

    /** Where the root wireframe is on the screen, in pixels. */
    val origin = IntArray(2)
    private val location = IntArray(2)

    /**
     * The topmost recorded wireframe under a point of [window], given in that window's pixels.
     * [out] receives the point measured from the root wireframe, in points.
     */
    fun locate(
        window: View,
        x: Float,
        y: Float,
        out: FloatArray,
    ): Int {
        val density = walker?.density ?: application.resources.displayMetrics.density
        window.getLocationOnScreen(location)
        out[0] = Math.round((location[0] - origin[0] + x) / density * 10f) / 10f
        out[1] = Math.round((location[1] - origin[1] + y) / density * 10f) / 10f
        val root = tree ?: return IdRegistry.ROOT_ID
        val windowId = ids.peek(window) ?: return IdRegistry.ROOT_ID
        val wireframe = root.children?.firstOrNull { it.id == windowId } ?: return IdRegistry.ROOT_ID
        return try {
            val walker = walker ?: return wireframe.id
            val found = under(walker, wireframe, x, y) ?: return wireframe.id
            // A touch on the view of a guest is the guest's to hand over (feature spec 012, rule 23).
            if (found.guest != null) TouchRecorder.GUEST else found.id
        } catch (_: Throwable) {
            // The view left between the reading and the touch.
            wireframe.id
        }
    }

    /** The deepest wireframe inside [wireframe] that contains the point, looking at the frontmost child first. */
    private fun under(
        walker: TreeWalker,
        wireframe: Wireframe,
        x: Float,
        y: Float,
    ): Wireframe? {
        val children = wireframe.children ?: return null
        for (index in children.indices.reversed()) {
            val child = children[index]
            if (!walker.contains(child.box, x, y)) continue
            return under(walker, child, x, y) ?: child
        }
        return null
    }
}

package io.rrmobile.kmp.compose.internal

import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import io.rrmobile.kmp.internal.Inherited
import io.rrmobile.kmp.internal.NativeRead
import io.rrmobile.kmp.internal.Wireframe

/** The native views inside the screens of the reading that is being made. */
internal class NativeViews(
    private val state: ReadState,
) {
    var found = ArrayList<NativeRead>()
        private set

    /** The window that is being read. */
    var window = 0

    fun begin() {
        found = ArrayList()
    }

    /**
     * The wireframe of a node that holds a native view. Where the platform's own SDK reads native
     * views, the node is a view that SDK fills, and this SDK's markers around it go with it
     * (feature spec 014, rules 36 and 38).
     */
    fun read(
        info: LayoutInfo,
        outer: LayoutCoordinates,
        parent: LayoutCoordinates?,
        node: NodePrivacy,
        ignored: Boolean,
    ): Wireframe {
        val view = state.tree.nativeView(info) ?: return state.placeholder(info, outer, parent, "native")
        val wireframe = state.placeholder(info, outer, parent, null)
        val mask =
            when (state.privacy.inherit(node.around, node.markers, node.identifier, false)) {
                Inherited.Mask -> true
                Inherited.Unmask -> false
                Inherited.None -> null
            }
        found.add(NativeRead(wireframe, view, mask, ignored, window))
        return wireframe
    }
}

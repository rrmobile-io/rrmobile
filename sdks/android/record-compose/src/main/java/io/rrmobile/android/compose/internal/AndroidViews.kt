package io.rrmobile.android.compose.internal

import android.view.View
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutInfo
import io.rrmobile.android.internal.ViewWalk
import io.rrmobile.android.internal.Wireframe

/** The Android views that composables show, which [views] records. */
internal class AndroidViews(
    private val views: ViewWalk,
) {
    /** Notes every recorded web view inside a blocked node as blocked. */
    fun blockWebViews(node: LayoutInfo) {
        val view = ComposeInternals.interopViewOf(node)
        if (view != null) {
            // An Android view inside Compose, and whatever it holds.
            views.blockWebViews(view)
            return
        }
        val children = ArrayList<LayoutInfo>()
        ComposeInternals.childrenOf(node, children)
        for (child in children) blockWebViews(child)
    }

    /**
     * Records [view], an Android view that a composable shows, into [wireframe], at [at] in it. The
     * view fills the node's innermost box. What the composables around it say about masking holds
     * inside it (rule 3), and a view with no identifier of its own has the composable's.
     */
    fun add(
        view: View,
        wireframe: Wireframe,
        at: Offset,
        scope: Int,
        identifier: String?,
    ) {
        val inside =
            try {
                views.view(view, at.x, at.y, scope, identifier)
            } catch (_: Throwable) {
                null
            }
        if (inside != null) {
            wireframe.add(inside)
            if (inside.identifier == identifier) wireframe.identifier = null
        }
    }
}

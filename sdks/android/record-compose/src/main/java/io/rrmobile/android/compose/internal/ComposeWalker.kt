package io.rrmobile.android.compose.internal

import android.view.View
import android.webkit.WebView
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import io.rrmobile.android.internal.ComposeDoor
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.ViewWalk
import io.rrmobile.android.internal.Wireframe

/**
 * Reads a Compose tree into wireframes. This is everything behind the [ComposeDoor]: the only
 * class the walk of Android views makes that names a Compose type, and it is made only in an app
 * that has Compose (feature spec 007, rule 40). Runs on the main thread, because Compose may only
 * be read there, and returns plain objects that any thread can use.
 */
internal class ComposeWalker(
    ids: IdRegistry,
    density: Float,
    rules: PrivacyRules,
    views: ViewWalk,
    webViews: MutableMap<WebView, Boolean>,
) : ComposeDoor {
    private val nodes = NodeReader(ids, density, rules, views, webViews)

    override var ignoreInside: Boolean
        get() = nodes.ignoreInside
        set(value) {
            nodes.ignoreInside = value
        }

    override fun begin() = nodes.begin()

    override fun end() = nodes.end()

    override fun isRoot(view: View): Boolean = ComposeInternals.isComposeRoot(view)

    override fun root(
        root: View,
        x: Float,
        y: Float,
        inherited: Int,
    ): Wireframe? = nodes.read(ComposeInternals.rootOf(root), null, null, x, y, inherited, false, null, false)

    override fun blockWebViews(root: View) = nodes.blockWebViews(ComposeInternals.rootOf(root))

    override fun contains(
        box: Any,
        x: Float,
        y: Float,
    ): Boolean {
        val coordinates = box as? LayoutCoordinates ?: return false
        if (!coordinates.isAttached) return false
        val local = coordinates.windowToLocal(Offset(x, y))
        return local.x >= 0f && local.y >= 0f && local.x < coordinates.size.width && local.y < coordinates.size.height
    }
}

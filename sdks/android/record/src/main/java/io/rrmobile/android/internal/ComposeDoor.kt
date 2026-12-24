package io.rrmobile.android.internal

import android.view.View

/**
 * The one door between the walk of Android views ([TreeWalker]) and everything that reads
 * Compose. The recorder is built against Compose and does not bring it into an app (feature
 * spec 007, rule 40), so no class that loads in an app without Compose may name a Compose type:
 * the view walk knows this interface, and the class behind it, [ComposeWalker], is made only when
 * [Toolkits.hasCompose] says Compose is there.
 */
internal interface ComposeDoor {
    /**
     * True while a native view is read that a marker of its guest's ignores: every input inside
     * it is ignored (feature spec 012, rule 35).
     */
    var ignoreInside: Boolean

    /** True for the Android view that hosts a Compose tree. */
    fun isRoot(view: View): Boolean

    /**
     * The wireframes of the Compose tree that [root] hosts, for the place of [root] in the view
     * around it: [x] and [y] are that place in pixels. [inherited] is what the views around it
     * say about masking (feature spec 007, rule 3).
     */
    fun root(root: View, x: Float, y: Float, inherited: Int): Wireframe?

    /** Notes every recorded web view inside the Compose tree of [root], which is blocked, as blocked. */
    fun blockWebViews(root: View)

    /**
     * Whether the point ([x], [y]), in pixels of the window, lies in [box], the [Wireframe.box] of
     * a wireframe that the Compose walk made.
     */
    fun contains(box: Any, x: Float, y: Float): Boolean

    /** A reading of the whole UI begins. */
    fun begin()

    /** The reading is over: what was kept for views it did not reach is let go. */
    fun end()
}

/** The way back through the door: what the Compose walk asks of the walk of Android views. */
internal interface ViewWalk {
    /**
     * Records [view], an Android view that a composable shows, and everything inside it, by the
     * rules for views (feature spec 007, rule 2). [x] and [y] are where it is drawn in the box of
     * the wireframe around it, in pixels. [inherited] is what the composables around it say about
     * masking (rule 3), and [identifier] the composable's own, for a view that has none.
     */
    fun view(view: View, x: Float, y: Float, inherited: Int, identifier: String?): Wireframe?

    /** Notes every recorded web view inside [view], which is blocked, as blocked. */
    fun blockWebViews(view: View)
}

/** Which toolkits the app has, found out once (feature spec 007, rule 40). */
internal object Toolkits {
    /**
     * True when Compose's UI is in the app. The class is looked up by name and not initialised;
     * consumer-rules.pro keeps its name in a shrunk app.
     */
    val hasCompose: Boolean by lazy {
        try {
            Class.forName("androidx.compose.ui.platform.AndroidComposeView", false, Toolkits::class.java.classLoader)
            true
        } catch (_: Throwable) {
            false
        }
    }
}

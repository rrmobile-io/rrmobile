package io.rrmobile.android.internal.widgets

import android.view.View
import io.rrmobile.android.internal.Wireframe

/**
 * What a view shows of its own, as wireframes placed in the view: `x` and `y` are measured from
 * the view's top left corner, in points.
 */
internal class ViewParts {
    /**
     * The one thing the view shows, when it shows one: its text or its picture, in the box that
     * is drawn in. When the view shows nothing else, this is recorded as the view itself, with
     * the view's ID and identifier (feature spec 007, rule 7). Otherwise it is a part like any other.
     */
    var main: Wireframe? = null

    /** Parts drawn before the views inside, from back to front: under [main]. */
    var behind: ArrayList<Wireframe>? = null

    /** Parts drawn over the views inside, from back to front. */
    var over: ArrayList<Wireframe>? = null

    /**
     * Parts drawn among the views inside: over the ones before [beforeChild] and under it, such
     * as the scrim Material draws behind a collapsing toolbar. Left out when that view is.
     */
    var between: ArrayList<Wireframe>? = null
    var beforeChild: View? = null

    /** The views inside are not recorded. */
    var leaf = false

    /** The view's own wireframe is all there is: no background, no parts, nothing inside. */
    var whole = false

    /**
     * What the view draws in its own drawing code is the widget's to read, or to leave: the walk
     * does not run it (feature spec 007, rule 29).
     */
    var ownsDrawing = false

    /**
     * True when part of what the view shows could not be recorded. A view that then shows
     * nothing at all is a placeholder (feature spec 007, rule 34).
     */
    var leftOut = false

    fun behind(part: Wireframe) {
        (behind ?: ArrayList<Wireframe>(2).also { behind = it }).add(part)
    }

    fun over(part: Wireframe) {
        (over ?: ArrayList<Wireframe>(2).also { over = it }).add(part)
    }
}

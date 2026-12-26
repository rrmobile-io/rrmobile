package io.rrmobile.android.internal.widgets

import android.view.View
import io.rrmobile.android.internal.TreeWalker
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.views.ViewReading

/**
 * How the views of some classes are recorded: a text, an input, an image, content with no
 * structure.
 *
 * The walk ([TreeWalker]) records what every view has: its box, its background and foreground,
 * the views inside it, and the privacy controls. A widget adds what a view of its classes shows
 * between its background and the views inside it. The walk asks its widgets in order and takes
 * the first that knows the view, so a widget for a class comes before the widget for a class it
 * extends.
 *
 * To record a class in a way of its own, write a widget and add it to [TreeWalker.widgets].
 */
internal interface Widget {
    /**
     * Reads [view]. [wireframe] is the view's own wireframe: a `view` in the view's bounds, with
     * its ID and identifier set. A widget that makes the view itself something else, such as a
     * placeholder, changes [wireframe]: its type and its properties. What the view shows in a box
     * of its own, such as a text inside padding, goes into the parts it returns. Null when this
     * widget does not know the view.
     *
     * [reading] holds what the walk found out about this view, and is only good until [read]
     * returns: the walk uses it again for the next view.
     */
    fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts?
}

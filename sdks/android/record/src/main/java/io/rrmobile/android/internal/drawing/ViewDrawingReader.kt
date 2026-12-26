package io.rrmobile.android.internal.drawing

import android.graphics.Canvas
import android.view.View
import io.rrmobile.android.internal.RecordingCanvas
import io.rrmobile.android.internal.views.ViewTraits
import java.lang.reflect.Method
import java.util.WeakHashMap

/**
 * Reads what a view draws in its own drawing code, `onDraw` (feature spec 007, rule 29): the
 * code runs into the recorder's canvas, which writes each call down and draws nothing, and comes
 * back as a drawing (specs/format/wireframes.md#drawings). No bitmap is made, and the view is
 * never asked to draw itself as a whole: `View.draw` would mark it as drawn and so change when
 * Android draws it next. Main thread only.
 *
 * Whose drawing code runs: a view whose class, or a class it extends, has an `onDraw` of its own
 * and is not part of Android itself. That is an app's own view and a library's, such as Material's
 * slider and a `RecyclerView` with its dividers. The drawing code of Android's own views is not
 * run. It draws drawables, which may be pictures, and it starts animations and asks for the next
 * frame, which would change the app: what such a view shows is read from its drawables instead.
 */
internal class ViewDrawingReader(
    private val density: Float,
    longest: Int,
) {
    private val canvas = RecordingCanvas(PlatformPaths, longest)

    /** What is kept about the few views whose drawing code turned out not to be safe to run every time. */
    private class Known {
        var failures = 0

        /** The view asked for another frame only because the recorder ran its drawing code. */
        var restless = false

        /** The frame that the view asked for when its code was last run has not been seen yet. */
        var echo = false

        /** When the window had last been drawn, at the last look at this view. */
        var frame = 0L
        var drawing: Map<String, Any?>? = null
        var leftOut = false
        var incomplete = false
    }

    private val known = WeakHashMap<View, Known>()

    /**
     * True when the last call of [read] found drawing code that drew something and left nothing
     * to record, such as only a bitmap and a text.
     */
    var leftOut = false
        private set

    /**
     * True when the last call of [read] found drawing code that drew anything that is not
     * recorded, or that failed: the drawing may then be less than the view shows.
     */
    var incomplete = false
        private set

    /**
     * Runs the drawing code of [view], a view of a class that has some ([declarer]), and returns its
     * drawing, in the view's box. Null when it drew nothing that is recorded, or failed: the view
     * is then recorded without it (feature spec 007, errors and edge cases).
     */
    fun read(view: View): Map<String, Any?>? {
        leftOut = false
        incomplete = false
        val method = onDraw ?: return null
        // A view that says it draws nothing, as a layout does unless told otherwise: Android
        // runs its drawing code only when it has a background or a foreground to draw as well.
        if (view.willNotDraw() && view.background == null && view.foreground == null) return null
        val about = if (known.isEmpty()) null else known[view]
        if (about != null && about.failures >= MAX_FAILURES) return null
        // Drawing code may ask for the next frame, as an animation does. A view that is waiting
        // to be drawn anyway loses nothing by that. One that was at rest and asks for a frame
        // because the recorder ran its code would make the recorder read it again, for ever. Its
        // code is then run again only once the window has been drawn for another reason than
        // that frame, and its last drawing is kept in between: the screen comes to rest, and a
        // change to the view is still found.
        val waiting = view.isDirty
        if (about != null && about.restless && !waiting) {
            val frame = view.drawingTime
            val asked = about.echo
            if (frame == about.frame || asked) {
                if (frame != about.frame) about.echo = false
                about.frame = frame
                leftOut = about.leftOut
                incomplete = about.incomplete
                return about.drawing
            }
        }
        // The view draws in the space of its content, which its scroll position moves.
        canvas.reset(density, view.width, view.height, view.scrollX.toFloat(), view.scrollY.toFloat(), tints = true, ofView = true)
        try {
            method.invoke(view, canvas)
        } catch (_: Throwable) {
            (about ?: Known().also { known[view] = it }).failures++
            incomplete = true
            return null
        }
        val drawn = canvas.result()
        val drawing = drawn.behind
        incomplete = drawn.leftOut
        leftOut = drawn.leftOut && drawing == null
        if (!waiting && view.isDirty) {
            val restless = about ?: Known().also { known[view] = it }
            restless.restless = true
            restless.echo = true
            restless.frame = view.drawingTime
            restless.drawing = drawing
            restless.leftOut = leftOut
            restless.incomplete = incomplete
        } else if (about != null && about.restless) {
            about.echo = false
            about.frame = view.drawingTime
            about.drawing = drawing
            about.leftOut = leftOut
            about.incomplete = incomplete
        }
        return drawing
    }

    companion object {
        /** After this many failures the drawing code of a view is not run again. */
        private const val MAX_FAILURES = 3

        /** The loader of Android's own classes. */
        private val PLATFORM: ClassLoader? = View::class.java.classLoader

        /**
         * The class that declares the `onDraw` a view of [type] runs, when that is not a class
         * of Android's own: such a view has drawing code that [read] runs. Null when it has
         * none. The answer for a class never changes, and [ViewTraits] keeps it. A shrunk app
         * keeps an override of this method under its name, because it overrides a method of the
         * platform.
         */
        fun declarer(type: Class<*>): Class<*>? {
            if (onDraw == null) return null
            var current: Class<*>? = type
            while (current != null && current.classLoader !== PLATFORM) {
                try {
                    current.getDeclaredMethod("onDraw", Canvas::class.java)
                    return current
                } catch (_: NoSuchMethodException) {
                    current = current.superclass
                } catch (_: Throwable) {
                    // A class that cannot be looked into, such as one built against something the app lacks.
                    return null
                }
            }
            return null
        }

        /**
         * `View.onDraw`, a protected method of the public API. Called on a view it runs the
         * view's own override. Null where it cannot be reached: then no drawing code is run.
         */
        private val onDraw: Method? =
            try {
                View::class.java.getDeclaredMethod("onDraw", Canvas::class.java).apply { isAccessible = true }
            } catch (_: Throwable) {
                null
            }
    }
}

package io.rrmobile.android.internal.recorder

import android.view.View
import android.view.ViewTreeObserver

/** Listens for draws on every window, and for touches on every window that has a callback. Main thread only. */
internal class WindowWatcher(
    private val touches: TouchRecorder,
    private val onDrawn: () -> Unit,
) {
    var windows: List<View> = emptyList()
        private set
    private val onDraw = ViewTreeObserver.OnDrawListener { onDrawn() }
    private val listening = HashSet<View>()

    /** Follows [current], when they are not the windows of the last call. */
    fun look(current: List<View>) {
        if (current == windows) return
        windows = current
        watch(current)
    }

    fun stop() {
        for (view in listening) removeDrawListener(view)
        listening.clear()
        touches.detachAll()
    }

    private fun watch(current: List<View>) {
        val gone = listening.filter { it !in current }
        for (view in gone) {
            removeDrawListener(view)
            listening.remove(view)
        }
        for (view in current) {
            if (listening.add(view)) {
                val observer = view.viewTreeObserver
                if (observer.isAlive) observer.addOnDrawListener(onDraw)
            }
        }
        touches.attach(current, ::windowOf)
    }

    private fun removeDrawListener(view: View) {
        try {
            val observer = view.viewTreeObserver
            if (observer.isAlive) observer.removeOnDrawListener(onDraw)
        } catch (_: Throwable) {
            // A window that is drawing right now. It is going away, and its listener with it.
        }
    }
}

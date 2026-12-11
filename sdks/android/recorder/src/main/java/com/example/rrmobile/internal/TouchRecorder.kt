package com.example.rrmobile.internal

import android.annotation.TargetApi
import android.view.KeyboardShortcutGroup
import android.view.Menu
import android.view.MotionEvent
import android.view.View
import android.view.Window
import com.example.rrmobile.Sampling
import com.example.rrmobile.TouchInteraction

/**
 * Records touches. Android hands every touch to the callback of the window it lands in before
 * any view sees it, so the recorder puts its own callback around the window's and passes
 * everything on unchanged. Main thread only.
 */
internal class TouchRecorder(
    private val sampling: Sampling,
    /** The wireframe under a point of a window, and that point measured from the root wireframe, in points. */
    private val locate: (window: View, x: Float, y: Float, out: FloatArray) -> Int,
    /** Queues an incremental event. The data is built when the event's timestamp is known. */
    private val emit: (build: (timestamp: Long) -> Map<String, Any?>) -> Unit,
    private val report: (Throwable) -> Unit,
) {
    private val wrapped = HashMap<View, Wrapper>()

    /** Android's pointer IDs of the fingers that are down, by the number the format gives each: 0 for the first. */
    private val fingers = ArrayList<Int?>()
    private val lastMoveAt = HashMap<Int, Long>()

    private class Position(val x: Float, val y: Float, val id: Int, val at: Long, val finger: Int)

    private val positions = ArrayList<Position>()
    private var collectingSince = 0L
    private val point = FloatArray(2)

    /** Wraps the callback of every window in [windows] that has one, and lets go of windows that are gone. */
    fun attach(windows: List<View>, windowOf: (View) -> Window?) {
        val gone = wrapped.keys.filter { it !in windows }
        for (view in gone) wrapped.remove(view)?.release()
        for (view in windows) {
            if (wrapped.containsKey(view)) continue
            val window = windowOf(view) ?: continue
            val callback = window.callback ?: continue
            if (callback is Wrapper) continue
            val wrapper = Wrapper(window, view, callback)
            window.callback = wrapper
            wrapped[view] = wrapper
        }
    }

    fun detachAll() {
        for (wrapper in wrapped.values) wrapper.release()
        wrapped.clear()
        fingers.clear()
        positions.clear()
    }

    /** Emits the collected touch positions once they have been collected for long enough. */
    fun tick(now: Long) {
        if (positions.isNotEmpty() && now - collectingSince >= sampling.touchMoveCallback) flushMoves()
    }

    private fun onTouch(window: View, event: MotionEvent) {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> {
                if (event.actionMasked == MotionEvent.ACTION_DOWN) fingers.clear()
                val index = event.actionIndex
                val finger = take(event.getPointerId(index))
                interaction(TouchInteraction.TouchStart, window, event, index, finger)
            }
            MotionEvent.ACTION_MOVE -> {
                val every = sampling.touchMove ?: return
                val now = System.currentTimeMillis()
                for (index in 0 until event.pointerCount) {
                    val finger = fingers.indexOf(event.getPointerId(index))
                    if (finger < 0) continue
                    val last = lastMoveAt[finger]
                    if (last != null && now - last < every) continue
                    lastMoveAt[finger] = now
                    val id = locate(window, event.getX(index), event.getY(index), point)
                    if (positions.isEmpty()) collectingSince = now
                    positions.add(Position(point[0], point[1], id, now, finger))
                }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP -> {
                val index = event.actionIndex
                val finger = fingers.indexOf(event.getPointerId(index))
                if (finger < 0) return
                // Where the finger went comes before the event that says it left.
                flushMoves()
                interaction(TouchInteraction.TouchEnd, window, event, index, finger)
                fingers[finger] = null
                lastMoveAt.remove(finger)
            }
            MotionEvent.ACTION_CANCEL -> {
                flushMoves()
                for (index in 0 until event.pointerCount) {
                    val finger = fingers.indexOf(event.getPointerId(index))
                    if (finger >= 0) interaction(TouchInteraction.TouchCancel, window, event, index, finger)
                }
                fingers.clear()
                lastMoveAt.clear()
            }
        }
    }

    /** The first finger down is 0, the next 1. A number is free again when its finger has left. */
    private fun take(pointerId: Int): Int {
        val free = fingers.indexOf(null)
        if (free >= 0) {
            fingers[free] = pointerId
            return free
        }
        fingers.add(pointerId)
        return fingers.size - 1
    }

    private fun interaction(type: TouchInteraction, window: View, event: MotionEvent, index: Int, finger: Int) {
        if (!sampling.touchInteraction || sampling.touchInteractions[type] == false) return
        val id = locate(window, event.getX(index), event.getY(index), point)
        val x = point[0]
        val y = point[1]
        val pointerType = when (event.getToolType(index)) {
            MotionEvent.TOOL_TYPE_STYLUS, MotionEvent.TOOL_TYPE_ERASER -> POINTER_PEN
            MotionEvent.TOOL_TYPE_MOUSE -> POINTER_MOUSE
            else -> POINTER_TOUCH
        }
        emit {
            linkedMapOf(
                "source" to Pipeline.SOURCE_INTERACTION,
                "type" to type.number,
                "id" to id,
                "x" to x,
                "y" to y,
                "pointerType" to pointerType,
                "pointerId" to finger,
            )
        }
    }

    private fun flushMoves() {
        if (positions.isEmpty()) return
        val batch = ArrayList(positions)
        positions.clear()
        emit { timestamp ->
            linkedMapOf(
                "source" to Pipeline.SOURCE_TOUCH_MOVE,
                "positions" to batch.map { position ->
                    val map = linkedMapOf<String, Any?>(
                        "x" to position.x,
                        "y" to position.y,
                        "id" to position.id,
                        "timeOffset" to minOf(0L, position.at - timestamp),
                    )
                    // Left out for the first finger.
                    if (position.finger != 0) map["pointerId"] = position.finger
                    map
                },
            )
        }
    }

    /**
     * The recorder's callback around a window's own. Every call goes on to [delegate]; touches
     * are looked at on the way.
     */
    private inner class Wrapper(
        private val window: Window,
        private val view: View,
        private val delegate: Window.Callback,
    ) : Window.Callback by delegate {
        private var active = true

        /** Takes the callback out again. If another one was put around it meanwhile, it stays and does nothing. */
        fun release() {
            active = false
            try {
                if (window.callback === this) window.callback = delegate
            } catch (_: Throwable) {
            }
        }

        override fun dispatchTouchEvent(event: MotionEvent): Boolean {
            if (active) {
                try {
                    onTouch(view, event)
                } catch (error: Throwable) {
                    report(error)
                }
            }
            return delegate.dispatchTouchEvent(event)
        }

        // Kotlin does not pass on the methods that have a default in the Java interface.
        override fun onProvideKeyboardShortcuts(data: MutableList<KeyboardShortcutGroup>?, menu: Menu?, deviceId: Int) {
            delegate.onProvideKeyboardShortcuts(data, menu, deviceId)
        }

        @TargetApi(26)
        override fun onPointerCaptureChanged(hasCapture: Boolean) {
            delegate.onPointerCaptureChanged(hasCapture)
        }
    }

    private companion object {
        // rrweb's PointerTypes.
        const val POINTER_MOUSE = 0
        const val POINTER_PEN = 1
        const val POINTER_TOUCH = 2
    }
}

package io.rrmobile.kmp.compose.internal

import androidx.compose.ui.geometry.Rect
import io.rrmobile.kmp.internal.PointerAction
import io.rrmobile.kmp.internal.PointerSample
import io.rrmobile.kmp.internal.ReaderHost
import java.awt.AWTEvent
import java.awt.Toolkit
import java.awt.event.AWTEventListener
import java.awt.event.InputEvent
import java.awt.event.MouseEvent
import kotlin.math.abs

/**
 * On the desktop every pointer reaches Compose as a mouse event of the window toolkit. This
 * listens to them where the toolkit hands them out, before the window that Compose draws in
 * gets them, and changes none (specs/platforms/kmp.md, "Touches and the mouse").
 */
internal actual fun watchPointers(
    state: RootState,
    host: ReaderHost,
): () -> Unit {
    val sampling = host.options.sampling
    val moves = sampling.touchMove != null
    if (!moves && !sampling.touchInteraction) return {}
    val watcher = PointerWatcher(state, host)
    val mask = AWTEvent.MOUSE_EVENT_MASK or (if (moves) AWTEvent.MOUSE_MOTION_EVENT_MASK else 0L)
    val toolkit = Toolkit.getDefaultToolkit()
    try {
        toolkit.addAWTEventListener(watcher, mask)
    } catch (error: Throwable) {
        // No access to the toolkit's events, as in a sandbox: the recording goes on without pointers.
        host.onReaderError(error)
        return {}
    }
    return {
        try {
            toolkit.removeAWTEventListener(watcher)
        } catch (_: Throwable) {
        }
    }
}

/** Runs on the thread of the window toolkit, which is the thread that runs Compose. */
private class PointerWatcher(
    private val state: RootState,
    private val host: ReaderHost,
) : AWTEventListener {
    private var down = false

    override fun eventDispatched(event: AWTEvent) {
        val mouse = event as? MouseEvent ?: return
        try {
            val action =
                when (mouse.id) {
                    MouseEvent.MOUSE_PRESSED -> if (down) return else PointerAction.Press

                    // A release is the last button coming up.
                    MouseEvent.MOUSE_RELEASED -> if (!down || mouse.modifiersEx and BUTTONS != 0) return else PointerAction.Release

                    MouseEvent.MOUSE_MOVED, MouseEvent.MOUSE_DRAGGED -> PointerAction.Move

                    else -> return
                }
            val frames = state.frames()
            if (frames == null) {
                down = false
                return
            }
            // A pointer that went down on the recorded screen is followed wherever it goes. Any
            // other event counts only in a window that the recording shows.
            if (!down && !shown(mouse, frames)) return
            if (action == PointerAction.Press) down = true
            if (action == PointerAction.Release) down = false
            val x = mouse.xOnScreen - frames[0].left.toDouble()
            val y = mouse.yOnScreen - frames[0].top.toDouble()
            host.onPointer(PointerSample(action, PointerSample.MOUSE, 0, x, y))
        } catch (error: Throwable) {
            host.onReaderError(error)
        }
    }

    /** Whether the event is for a surface that Compose draws one of the recorded trees on. */
    private fun shown(
        mouse: MouseEvent,
        frames: List<Rect>,
    ): Boolean {
        val component = mouse.component ?: return false
        if (!component.isShowing) return false
        val at = component.locationOnScreen
        return frames.any { frame ->
            abs(frame.left - at.x) <= 1 && abs(frame.top - at.y) <= 1 &&
                abs(frame.width - component.width) <= 1 && abs(frame.height - component.height) <= 1
        }
    }

    private companion object {
        const val BUTTONS = InputEvent.BUTTON1_DOWN_MASK or InputEvent.BUTTON2_DOWN_MASK or InputEvent.BUTTON3_DOWN_MASK
    }
}

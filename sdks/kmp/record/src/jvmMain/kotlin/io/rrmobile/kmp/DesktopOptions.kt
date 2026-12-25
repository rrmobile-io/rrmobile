package io.rrmobile.kmp

import java.awt.AWTEvent
import java.awt.EventQueue
import java.awt.Frame
import java.awt.KeyboardFocusManager
import java.awt.Toolkit
import java.awt.Window
import java.awt.event.AWTEventListener
import java.awt.event.ComponentEvent
import java.awt.event.WindowEvent
import javax.swing.Timer

/** When a desktop app counts as in the background (specs/platforms/kmp.md, "Lifecycle and keyboard"). */
public enum class DesktopBackground {
    /** While the app's first window is minimized or hidden. A window that only lost the focus is still in front. */
    HIDDEN,

    /** As [HIDDEN], and also while no window of the app has the focus. */
    UNFOCUSED,
}

/** What only the desktop has. The second argument of the desktop's `record`, and of the uploader's `start`. */
public class DesktopOptions(
    public val background: DesktopBackground = DesktopBackground.HIDDEN,
)

/**
 * Watches the app's windows and says when the app goes to the background and returns. It
 * listens to the window events of AWT and touches no window. Used on the event dispatch thread.
 */
internal class DesktopLifecycle(
    private val mode: DesktopBackground,
    private val onChange: (background: Boolean) -> Unit,
) {
    private var first: Frame? = null
    private var background = false

    // A window that hands the focus to another window of the app has no focus for a moment:
    // the state is looked at once the events have settled.
    private val settle = Timer(SETTLE_MS) { evaluate() }.apply { isRepeats = false }
    private val listener =
        AWTEventListener { event ->
            // A window that is hidden or shown while another app is in front tells so only as a component.
            val window =
                event is WindowEvent ||
                    (event.source is Window && (event.id == ComponentEvent.COMPONENT_HIDDEN || event.id == ComponentEvent.COMPONENT_SHOWN))
            if (window) settle.restart()
        }

    fun start() {
        try {
            Toolkit.getDefaultToolkit().addAWTEventListener(
                listener,
                AWTEvent.WINDOW_EVENT_MASK or AWTEvent.WINDOW_STATE_EVENT_MASK or AWTEvent.WINDOW_FOCUS_EVENT_MASK or
                    AWTEvent.COMPONENT_EVENT_MASK,
            )
        } catch (_: Throwable) {
            // No access to the window events, as in a sandbox: the app then always counts as in front.
        }
    }

    fun stop() {
        settle.stop()
        try {
            Toolkit.getDefaultToolkit().removeAWTEventListener(listener)
        } catch (_: Throwable) {
        }
    }

    private fun evaluate() {
        if (!EventQueue.isDispatchThread()) return
        // The first window is the first one that was shown, for as long as it exists.
        if (first?.isDisplayable != true) first = Frame.getFrames().firstOrNull { it.isShowing } ?: first
        val window = first ?: return
        val hidden = !window.isShowing || (window.extendedState and Frame.ICONIFIED) != 0
        val unfocused =
            mode == DesktopBackground.UNFOCUSED &&
                KeyboardFocusManager.getCurrentKeyboardFocusManager().activeWindow == null
        val now = hidden || unfocused
        if (now == background) return
        background = now
        onChange(now)
    }

    private companion object {
        const val SETTLE_MS = 150
    }
}

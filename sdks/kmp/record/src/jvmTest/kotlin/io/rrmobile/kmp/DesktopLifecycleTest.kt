package io.rrmobile.kmp

import java.awt.EventQueue
import java.awt.Frame
import java.awt.GraphicsEnvironment
import java.util.concurrent.CopyOnWriteArrayList
import javax.swing.JFrame
import kotlin.test.Test
import kotlin.test.assertEquals

/** When a desktop app counts as in the background (specs/platforms/kmp.md, "Lifecycle and keyboard"), with a real window. */
class DesktopLifecycleTest {
    private fun onEdt(block: () -> Unit) = EventQueue.invokeAndWait(block)

    private fun await(
        seen: List<Boolean>,
        size: Int,
    ) {
        val deadline = System.currentTimeMillis() + 5_000
        while (seen.size < size && System.currentTimeMillis() < deadline) Thread.sleep(20)
        // Nothing more follows.
        Thread.sleep(400)
    }

    @Test
    fun aMinimizedOrHiddenFirstWindowIsTheBackground() {
        // A machine with no screen, such as a build server, has no window to minimize.
        if (GraphicsEnvironment.isHeadless()) return
        val seen = CopyOnWriteArrayList<Boolean>()
        // What the window system itself says of the first window, apart from the code under test.
        val states = CopyOnWriteArrayList<Int>()
        lateinit var frame: JFrame
        lateinit var second: JFrame
        lateinit var lifecycle: DesktopLifecycle
        onEdt {
            frame =
                JFrame("first").apply {
                    setSize(200, 100)
                    isVisible = true
                    addWindowStateListener { states += it.newState }
                }
            lifecycle = DesktopLifecycle(DesktopBackground.HIDDEN) { seen += it }
            lifecycle.start()
        }
        try {
            // Another window of the app opens and closes: the app stays in front.
            onEdt {
                second =
                    JFrame("second").apply {
                        setSize(200, 100)
                        isVisible = true
                    }
            }
            Thread.sleep(600)
            onEdt { second.dispose() }
            Thread.sleep(600)
            assertEquals(emptyList(), seen.toList())

            onEdt { frame.extendedState = Frame.ICONIFIED }
            await(seen, 1)
            // A screen with no window manager, such as the virtual one of a build server, minimizes
            // no window and sends no event for it: there only hiding is checked.
            val minimizes = states.isNotEmpty()
            onEdt { frame.extendedState = Frame.NORMAL }
            if (minimizes) await(seen, 2)
            val before = if (minimizes) listOf(true, false) else emptyList()
            assertEquals(before, seen.toList())

            onEdt { frame.isVisible = false }
            await(seen, before.size + 1)
            onEdt { frame.isVisible = true }
            await(seen, before.size + 2)
            assertEquals(before + listOf(true, false), seen.toList())
        } finally {
            onEdt {
                lifecycle.stop()
                frame.dispose()
            }
        }
    }
}

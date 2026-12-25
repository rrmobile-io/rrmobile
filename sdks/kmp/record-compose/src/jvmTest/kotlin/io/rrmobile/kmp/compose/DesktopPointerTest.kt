package io.rrmobile.kmp.compose

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.ui.Modifier
import androidx.compose.ui.awt.ComposePanel
import androidx.compose.ui.unit.dp
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.PointerAction
import io.rrmobile.kmp.internal.PointerSample
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import java.awt.Component
import java.awt.EventQueue
import java.awt.GraphicsEnvironment
import java.awt.event.InputEvent
import java.awt.event.MouseEvent
import java.util.concurrent.CopyOnWriteArrayList
import javax.swing.JFrame
import javax.swing.JPanel
import javax.swing.SwingUtilities
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** The mouse of a real window reaches the recording (specs/platforms/kmp.md, "Touches and the mouse"). */
@OptIn(RRMobileInternalApi::class)
class DesktopPointerTest {
    private class Host : ReaderHost {
        override val options = RecordOptions()
        val readings = CopyOnWriteArrayList<Reading>()
        val errors = CopyOnWriteArrayList<Throwable>()
        val pointers = CopyOnWriteArrayList<PointerSample>()

        override fun onReading(reading: Reading) {
            readings.add(reading)
        }

        override fun onReaderError(error: Throwable) {
            errors.add(error)
        }

        override fun onPointer(sample: PointerSample) {
            pointers.add(sample)
        }
    }

    private fun onEdt(block: () -> Unit) = EventQueue.invokeAndWait(block)

    private fun send(
        to: Component,
        id: Int,
        x: Int,
        y: Int,
        held: Int = 0,
        button: Int = MouseEvent.NOBUTTON,
    ) {
        val clicks = if (button == MouseEvent.NOBUTTON) 0 else 1
        to.dispatchEvent(MouseEvent(to, id, System.currentTimeMillis(), held, x, y, clicks, false, button))
    }

    @Test
    fun theMouseOfTheRecordedWindowIsHandedOverAndNoOtherWindows() {
        // A machine with no screen, such as a build server, has no window to move a mouse over.
        if (GraphicsEnvironment.isHeadless()) return
        val host = Host()
        RecorderBridge.setHost(host)
        lateinit var frame: JFrame
        lateinit var other: JFrame
        lateinit var panel: ComposePanel
        lateinit var plain: JPanel
        try {
            onEdt {
                panel = ComposePanel()
                panel.setContent {
                    RRMobileRoot { Box(Modifier.fillMaxSize()) { Box(Modifier.size(100.dp, 40.dp)) } }
                }
                frame =
                    JFrame("recorded").apply {
                        contentPane.add(panel)
                        setSize(400, 300)
                        setLocation(120, 120)
                        isVisible = true
                    }
                // A window of the app that the recording does not show, on top of the first.
                plain = JPanel()
                other =
                    JFrame("other").apply {
                        contentPane.add(plain)
                        setSize(400, 300)
                        setLocation(140, 140)
                        isVisible = true
                    }
            }
            val deadline = System.currentTimeMillis() + 10_000
            while (host.readings.isEmpty() && System.currentTimeMillis() < deadline) Thread.sleep(20)
            assertTrue(host.readings.isNotEmpty(), "the window was read")
            val root = host.readings.last().root

            onEdt {
                // What Compose draws on, and gets its mouse events through.
                val surface = SwingUtilities.getDeepestComponentAt(panel, 30, 20)
                assertEquals(root.width.toInt() to root.height.toInt(), surface.width to surface.height)
                val left = InputEvent.BUTTON1_DOWN_MASK
                val right = InputEvent.BUTTON3_DOWN_MASK
                send(plain, MouseEvent.MOUSE_MOVED, 30, 20)
                send(plain, MouseEvent.MOUSE_PRESSED, 30, 20, left, MouseEvent.BUTTON1)
                send(plain, MouseEvent.MOUSE_RELEASED, 30, 20, 0, MouseEvent.BUTTON1)
                send(surface, MouseEvent.MOUSE_MOVED, 30, 20)
                send(surface, MouseEvent.MOUSE_PRESSED, 30, 20, left, MouseEvent.BUTTON1)
                // A second button goes down and the first comes up: the pointer is still down.
                send(surface, MouseEvent.MOUSE_PRESSED, 30, 20, left or right, MouseEvent.BUTTON3)
                send(surface, MouseEvent.MOUSE_RELEASED, 30, 20, right, MouseEvent.BUTTON1)
                send(surface, MouseEvent.MOUSE_DRAGGED, -15, 60, right)
                send(surface, MouseEvent.MOUSE_RELEASED, -15, 60, 0, MouseEvent.BUTTON3)
                send(surface, MouseEvent.MOUSE_EXITED, 30, 20)
            }
            assertEquals(emptyList(), host.errors.map { it.toString() })
            assertEquals(
                listOf(
                    Triple(PointerAction.Move, 30.0, 20.0),
                    Triple(PointerAction.Press, 30.0, 20.0),
                    Triple(PointerAction.Move, -15.0, 60.0),
                    Triple(PointerAction.Release, -15.0, 60.0),
                ),
                host.pointers.map { Triple(it.action, it.x, it.y) },
            )
            assertTrue(host.pointers.all { it.device == PointerSample.MOUSE })

            // A recording that ends hears no more.
            RecorderBridge.setHost(null)
            Thread.sleep(300)
            onEdt { send(SwingUtilities.getDeepestComponentAt(panel, 30, 20), MouseEvent.MOUSE_MOVED, 40, 20) }
            assertEquals(4, host.pointers.size)
        } finally {
            RecorderBridge.setHost(null)
            onEdt {
                other.dispose()
                frame.dispose()
            }
        }
    }
}

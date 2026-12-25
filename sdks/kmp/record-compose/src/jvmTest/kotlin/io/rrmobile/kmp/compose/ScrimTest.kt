package io.rrmobile.kmp.compose

import androidx.compose.foundation.layout.Box
import androidx.compose.material3.Text
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.Popup
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** The scrim Compose draws behind a dialog (feature spec 013, rule 36). */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class ScrimTest {
    private class Host(
        override val options: RecordOptions = RecordOptions(),
    ) : ReaderHost {
        val readings = ArrayList<Reading>()
        val errors = ArrayList<Throwable>()

        override fun onReading(reading: Reading) {
            readings.add(reading)
        }

        override fun onReaderError(error: Throwable) {
            errors.add(error)
        }
    }

    private fun reading(check: ComposeUiTest.(Host) -> Unit) =
        runComposeUiTest {
            val host = Host()
            RecorderBridge.setHost(host)
            try {
                check(host)
                assertEquals(emptyList(), host.errors.map { it.toString() })
            } finally {
                RecorderBridge.setHost(null)
            }
        }

    private fun ComposeUiTest.read(host: Host): Reading {
        waitForIdle()
        mainClock.advanceTimeBy(400)
        waitForIdle()
        return host.readings.last()
    }

    private fun texts(node: Wireframe): List<Any?> = listOfNotNull(node.props["text"]) + node.children.flatMap(::texts)

    @Test
    fun aDialogsScrimIsAViewOfItsColorOverTheScreenAndUnderTheDialog() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Box {
                        Text("Under")
                        Dialog(onDismissRequest = {}, properties = DialogProperties(scrimColor = Color(0x80112233))) { Text("Over") }
                    }
                }
            }
            val reading = read(host)
            val root = reading.root
            assertEquals(3, root.children.size)
            assertEquals(listOf<Any?>("Under"), texts(root.children[0]))
            val scrim = root.children[1]
            assertEquals("view", scrim.type)
            assertEquals("#11223380", scrim.style["backgroundColor"])
            assertEquals(root.width, scrim.width)
            assertEquals(root.height, scrim.height)
            assertEquals(0.0, scrim.x)
            assertTrue(scrim.children.isEmpty())
            assertEquals(setOf(scrim.id), reading.scrims)
            assertEquals(listOf<Any?>("Over"), texts(root.children[2]))
            // The scrim keeps its ID from one reading to the next.
            mainClock.advanceTimeBy(400)
            assertEquals(scrim.id, read(host).root.children[1].id)
        }

    @Test
    fun aPopupAndADialogInsideADialogHaveTheirOwn() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Box {
                        Text("Under")
                        Popup { Text("Popup") }
                        Dialog(onDismissRequest = {}, properties = DialogProperties(scrimColor = Color(0xFF000000))) {
                            Box {
                                Text("First")
                                Dialog(onDismissRequest = {}, properties = DialogProperties(scrimColor = Color(0xFFFF0000))) {
                                    Text("Second")
                                }
                            }
                        }
                    }
                }
            }
            val root = read(host).root
            val shown =
                root.children.map { child ->
                    child.style["backgroundColor"]?.takeIf { child.children.isEmpty() } ?: texts(child).joinToString()
                }
            assertEquals(listOf<Any?>("Under", "Popup", "#000000", "First", "#ff0000", "Second"), shown)
        }
}

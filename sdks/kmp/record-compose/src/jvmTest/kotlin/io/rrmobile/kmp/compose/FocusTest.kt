package io.rrmobile.kmp.compose

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.requestFocus
import androidx.compose.ui.test.runComposeUiTest
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.Differ
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** The input that has the focus, as the reader says it (specs/platforms/kmp.md, "How the UI is observed", rule 3). */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class FocusTest {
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

    private fun ComposeUiTest.read(host: Host): Wireframe {
        waitForIdle()
        mainClock.advanceTimeBy(400)
        waitForIdle()
        return host.readings.last().root
    }

    private fun all(root: Wireframe): List<Wireframe> = listOf(root) + root.children.flatMap { all(it) }

    private fun Wireframe.find(identifier: String): Wireframe = all(this).first { it.props["identifier"] == identifier }

    @Test
    fun theFieldWithTheFocusIsMarkedAndAChangeOfItIsAFocusAndABlur() =
        runComposeUiTest {
            val host = Host()
            RecorderBridge.setHost(host)
            try {
                setContent {
                    RRMobileRoot {
                        Column {
                            BasicTextField(value = "Lyon", onValueChange = {}, modifier = Modifier.testTag("city"))
                            BasicTextField(value = "Rue", onValueChange = {}, modifier = Modifier.testTag("street"))
                        }
                    }
                }
                val before = read(host)
                assertFalse(before.find("city").focused)
                assertFalse(before.find("street").focused)

                onNodeWithTag("city").requestFocus()
                val first = read(host)
                assertTrue(first.find("city").focused)
                val gained = Differ.diff(before, first)
                assertEquals(listOf(first.find("city").id), gained.focused)
                assertTrue(gained.blurred.isEmpty())
                // The focus is no property of the wireframe: it is not written into the recording.
                assertFalse(first.find("city").toMap().containsKey("focused"))

                onNodeWithTag("street").requestFocus()
                val second = read(host)
                val moved = Differ.diff(first, second)
                assertEquals(listOf(second.find("city").id), moved.blurred)
                assertEquals(listOf(second.find("street").id), moved.focused)
                assertEquals(emptyList(), host.errors.map { it.toString() })
            } finally {
                RecorderBridge.setHost(null)
            }
        }
}

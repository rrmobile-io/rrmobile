package io.rrmobile.kmp.compose

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.Checkbox
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.RadioButton
import androidx.compose.material3.RangeSlider
import androidx.compose.material3.Slider
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.unit.dp
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.Differ
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/**
 * Ignored controls (specs/api/privacy.md, "Ignore", rule 5): once recorded, nothing of them changes.
 * Each is shown twice, once ignored and once not. The one with no marker shows that the change
 * would be recorded, so the ignored one is quiet for the right reason.
 */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class IgnoredControlsTest {
    private class Host : ReaderHost {
        override val options = RecordOptions { maskAllInputs = false }
        lateinit var last: Wireframe

        override fun onReading(reading: Reading) {
            last = reading.root
        }

        override fun onReaderError(error: Throwable) = throw error
    }

    private var on by mutableStateOf(false)
    private var level by mutableStateOf(0.1f)

    private val controls: Map<String, @Composable (Modifier) -> Unit> =
        mapOf(
            "slider" to { Slider(level, {}, it.width(200.dp)) },
            "range" to { RangeSlider(0f..level, {}, it.width(200.dp)) },
            "switch" to { Switch(on, {}, it) },
            "check" to { Checkbox(on, {}, it) },
            "radio" to { RadioButton(on, {}, it) },
            "row" to { modifier ->
                Row(modifier.toggleable(on, role = Role.Switch) {}) {
                    Text("Offers")
                    Switch(on, null)
                }
            },
        )

    private fun all(root: Wireframe): List<Wireframe> = listOf(root) + root.children.flatMap { all(it) }

    private fun ids(
        root: Wireframe,
        identifier: String,
    ): Set<Int> = all(all(root).single { it.props["identifier"] == identifier }).map { it.id }.toSet()

    private fun ComposeUiTest.read(host: Host): Wireframe {
        waitForIdle()
        mainClock.advanceTimeBy(400)
        waitForIdle()
        return host.last
    }

    @Test
    fun nothingOfAnIgnoredControlChanges() =
        runComposeUiTest {
            val host = Host()
            RecorderBridge.setHost(host)
            try {
                setContent {
                    MaterialTheme {
                        RRMobileRoot {
                            Column {
                                for ((name, control) in controls) {
                                    control(Modifier.testTag(name).rrIgnore())
                                    control(Modifier.testTag("${name}_free"))
                                }
                            }
                        }
                    }
                }
                val before = read(host)
                on = true
                level = 0.9f
                val after = read(host)
                Differ.holdIgnored(before, after)
                val changed = changedIds(before, after)
                for (name in controls.keys) {
                    assertEquals(emptySet(), changed intersect ids(before, name), "$name is ignored")
                    assertTrue((changed intersect ids(before, "${name}_free")).isNotEmpty(), "$name with no marker")
                }
            } finally {
                RecorderBridge.setHost(null)
            }
        }

    /** The wireframes that are not the same in both trees. */
    private fun changedIds(
        before: Wireframe,
        after: Wireframe,
    ): Set<Int> {
        fun looks(root: Wireframe) =
            all(root).associate { node ->
                node.id to listOf(node.type, node.x, node.y, node.width, node.height, node.props, node.style, node.children.map { it.id })
            }
        val was = looks(before)
        val now = looks(after)
        return (was.keys + now.keys).filter { was[it] != now[it] }.toSet()
    }
}

package io.rrmobile.android

import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.toggleable
import androidx.compose.material3.Checkbox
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
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrIgnore
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Ignored Compose controls (specs/api/privacy.md, "Ignore", rule 5): once recorded, nothing of them
 * changes. Each is shown twice, once ignored and once not. The one with no marker shows that the
 * change would be recorded, so the ignored one is quiet for the right reason.
 */
@RunWith(AndroidJUnit4::class)
class IgnoredControlsTest : RecorderTest() {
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

    /** The IDs that the events since [mark] change something of. */
    private fun touched(mark: Int): Set<Any?> {
        val ids = HashSet<Any?>()
        since(mark).incremental(5).forEach { ids.add(it["id"]) }
        for (data in since(mark).incremental(0)) {
            for (change in data.list("removes") + data.list("texts") + data.list("attributes")) ids.add(change["id"])
            for (change in data.list("removes") + data.list("adds")) ids.add(change["parentId"])
        }
        return ids
    }

    @Test
    fun nothingOfAnIgnoredControlChanges() {
        val all =
            snapshot("ignored-controls", RecordOptions { maskAllInputs = false }) {
                for ((name, control) in controls) {
                    control(Modifier.testTag(name).rrIgnore())
                    control(Modifier.testTag("${name}_free"))
                }
            }
        val mark = events.size
        rule.runOnUiThread {
            on = true
            level = 0.9f
        }
        settle()
        val touched = touched(mark)
        val leaks = controls.keys.filter { name -> flatten(all.tagged(name)).any { it["id"] in touched } }
        assertEquals("ignored, and still recorded", emptyList<String>(), leaks)
        for (name in controls.keys) {
            assertTrue("$name with no marker", flatten(all.tagged("${name}_free")).any { it["id"] in touched })
        }
    }
}

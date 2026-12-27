package io.rrmobile.kmp.compose

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.requestFocus
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.unit.LayoutDirection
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
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** The input of a Compose text field is where its letters are (specs/platforms/android.md, "Inputs", rules 6 to 8). */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class InputPlaceTest {
    private class Host : ReaderHost {
        override val options = RecordOptions { maskAllInputs = false }
        lateinit var last: Wireframe

        override fun onReading(reading: Reading) {
            last = reading.root
        }

        override fun onReaderError(error: Throwable) = throw error
    }

    private fun reading(
        content: @Composable () -> Unit,
        check: ComposeUiTest.(Host) -> Unit,
    ) = runComposeUiTest {
        val host = Host()
        RecorderBridge.setHost(host)
        try {
            setContent { MaterialTheme { RRMobileRoot { Column { content() } } } }
            check(host)
        } finally {
            RecorderBridge.setHost(null)
        }
    }

    private fun ComposeUiTest.read(host: Host): Wireframe {
        waitForIdle()
        mainClock.advanceTimeBy(400)
        waitForIdle()
        return host.last
    }

    private fun all(root: Wireframe): List<Wireframe> = listOf(root) + root.children.flatMap { all(it) }

    private fun Wireframe.find(identifier: String): Wireframe = all(this).single { it.props["identifier"] == identifier }

    private fun Wireframe.input(): Wireframe = all(this).single { it.type == "input" }

    /** Where the input is in [field]. */
    private fun place(field: Wireframe): Pair<Double, Double> {
        fun find(
            node: Wireframe,
            x: Double,
            y: Double,
        ): Pair<Double, Double>? = if (node.type == "input") x to y else node.children.firstNotNullOfOrNull { find(it, x + it.x, y + it.y) }
        return find(field, 0.0, 0.0)!!
    }

    private fun assertPlace(
        root: Wireframe,
        tag: String,
        x: Double,
        y: Double,
    ) {
        val field = root.find(tag)
        assertEquals("view", field.type, tag)
        val found = place(field)
        assertEquals(x, found.first, 1.0, "$tag x")
        assertEquals(y, found.second, 1.0, "$tag y")
        assertEquals(24.0, field.input().height, 1.0, "$tag height")
    }

    @Test
    fun materialFieldsHoldTheInputWhereTheLettersAre() {
        val icon: @Composable () -> Unit = { Spacer(Modifier.size(24.dp).background(Color.Red)) }
        reading({
            TextField("abc", {}, Modifier.testTag("filled"), label = { Text("Label") }, singleLine = true)
            TextField("", {}, Modifier.testTag("empty"), placeholder = { Text("Type here") }, singleLine = true)
            TextField(rememberTextFieldState("abc"), Modifier.testTag("state"), label = { Text("Label") })
            TextField("abc", {}, Modifier.testTag("suffix"), suffix = { Text("kg") }, singleLine = true)
            OutlinedTextField("abc", {}, Modifier.testTag("outlined"), label = { Text("Label") }, singleLine = true)
            OutlinedTextField("abc", {}, Modifier.testTag("icon"), leadingIcon = icon, singleLine = true)
        }) { host ->
            val root = read(host)
            assertPlace(root, "filled", 16.0, 24.0)
            assertPlace(root, "empty", 16.0, 16.0)
            assertPlace(root, "state", 16.0, 24.0)
            assertPlace(root, "suffix", 16.0, 16.0)
            // The box of an outlined field starts under the room its label takes above it.
            assertPlace(root, "outlined", 16.0, 16.0)
            assertPlace(root, "icon", 52.0, 16.0)
            assertEquals(listOf<Any?>("Type here"), all(root.find("empty")).filter { it.type == "text" }.map { it.props["text"] })
        }
    }

    @Test
    fun aFieldWithNothingButLettersIsTheInputAlone() =
        reading({
            BasicTextField("abc", {}, Modifier.testTag("alone").width(200.dp), singleLine = true)
            BasicTextField(rememberTextFieldState("abc"), Modifier.testTag("state").width(200.dp))
            BasicTextField("abc", {}, Modifier.testTag("high").width(200.dp).height(60.dp), singleLine = true)
            BasicTextField("a\nb", {}, Modifier.testTag("area").width(200.dp).height(60.dp))
            BasicTextField("42", {}, Modifier.testTag("code"), decorationBox = {
                Row {
                    Text("4")
                    Text("2")
                }
            })
            Box(Modifier.testTag("around")) {
                BasicTextField("abc", {}, Modifier.width(200.dp).background(Color.Yellow).padding(12.dp), singleLine = true)
            }
        }) { host ->
            val root = read(host)
            for (tag in listOf("alone", "state", "high", "area")) {
                assertEquals("input", root.find(tag).type, tag)
                assertEquals(200.0, root.find(tag).width, 1.0, tag)
            }
            // One line is as high as its letters, where they are, and several have the room there is.
            assertEquals(root.find("alone").height, root.find("high").height, 1.0)
            assertTrue(root.find("high").height < 40.0)
            assertEquals(60.0, root.find("area").height, 1.0)
            // A field that shows its value its own way has no place where Compose draws it.
            assertEquals("input", root.find("code").type)
            // The letters are inside the padding.
            assertEquals(12.0, place(root.find("around")).first, 1.0)
            assertEquals(12.0, place(root.find("around")).second, 1.0)
        }

    @Test
    fun theLettersAreOnTheirSideRightToLeft() =
        reading({
            CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                OutlinedTextField(
                    "abc",
                    {},
                    Modifier.testTag("field").width(300.dp),
                    leadingIcon = { Spacer(Modifier.size(24.dp).background(Color.Red)) },
                    singleLine = true,
                )
            }
        }) { host ->
            val field = read(host).find("field")
            assertEquals(16.0, place(field).first, 1.0)
            assertEquals(300.0 - 16.0 - 52.0, field.input().width, 1.0)
        }

    @Test
    fun aBlockInsideTheFieldAroundTheLettersHidesTheInput() =
        reading({
            BasicTextField("kqxw", {}, Modifier.testTag("field"), decorationBox = { inner -> Box(Modifier.rrBlock()) { inner() } })
        }) { host ->
            val root = read(host)
            assertTrue(all(root).any { it.type == "placeholder" })
            assertFalse(all(root).any { "kqxw" in it.props.values })
        }

    @Test
    fun anIgnoredFieldStaysAsItWasAndItsFocusIsRecorded() {
        var value by mutableStateOf("")
        reading({
            TextField(
                value,
                { value = it },
                Modifier.testTag("field").rrIgnore(),
                supportingText = { Text("${value.length} of 20") },
                singleLine = true,
            )
        }) { host ->
            val before = read(host)
            onNodeWithTag("field").requestFocus()
            onNodeWithTag("field").performTextInput("kqxw")
            val after = read(host)
            assertEquals("kqxw", after.find("field").input().props["value"])
            Differ.holdIgnored(before, after)
            val changes = Differ.diff(before, after)
            assertEquals("", after.find("field").input().props["value"])
            assertTrue(all(after).any { it.props["text"] == "0 of 20" })
            assertEquals(listOf(before.find("field").input().id), changes.focused)
            // Kept from reading to reading: the focus is still there, and leaves with the field's.
            assertTrue(after.find("field").input().focused)
        }
    }
}

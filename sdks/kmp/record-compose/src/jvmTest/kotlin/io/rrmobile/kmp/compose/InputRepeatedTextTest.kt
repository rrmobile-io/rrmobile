package io.rrmobile.kmp.compose

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.EnterTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextClearance
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** A text inside a masked field that repeats what was typed is masked (specs/platforms/android.md, "Inputs", rule 5). */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class InputRepeatedTextTest {
    private class Host(
        override val options: RecordOptions = RecordOptions(),
    ) : ReaderHost {
        val roots = ArrayList<Wireframe>()

        override fun onReading(reading: Reading) {
            roots.add(reading.root)
        }

        override fun onReaderError(error: Throwable) = throw error
    }

    private fun reading(
        options: RecordOptions = RecordOptions(),
        check: ComposeUiTest.(Host) -> Unit,
    ) = runComposeUiTest {
        val host = Host(options)
        RecorderBridge.setHost(host)
        try {
            check(host)
        } finally {
            RecorderBridge.setHost(null)
        }
    }

    private fun ComposeUiTest.read(host: Host): Wireframe {
        waitForIdle()
        mainClock.advanceTimeBy(400)
        waitForIdle()
        return host.roots.last()
    }

    private fun all(root: Wireframe): List<Wireframe> = listOf(root) + root.children.flatMap { all(it) }

    private fun Wireframe.find(identifier: String): Wireframe = all(this).first { it.props["identifier"] == identifier }

    private fun Wireframe.texts(): List<Any?> = all(this).filter { it.type == "text" }.map { it.props["text"] }

    /** No text and no value of any reading holds one of [signs]. */
    private fun assertNoneOf(
        host: Host,
        signs: String,
    ) {
        val recorded =
            host.roots
                .flatMap { all(it) }
                .flatMap { listOf(it.props["text"], it.props["value"]) }
                .filterIsInstance<String>()
        assertTrue(recorded.isNotEmpty())
        assertEquals(emptyList(), recorded.filter { text -> text.any { it in signs } })
    }

    /** A field that draws one box for each of five digits, as a code entry does. */
    @Composable
    private fun Code(
        tag: String,
        start: String,
        modifier: Modifier = Modifier,
        options: KeyboardOptions = KeyboardOptions.Default,
    ) {
        var value by remember { mutableStateOf(start) }
        BasicTextField(value, { value = it }, modifier.testTag(tag), keyboardOptions = options, decorationBox = {
            Column {
                Text("Enter your code")
                Row { repeat(5) { Box(Modifier.size(30.dp)) { Text(value.getOrNull(it)?.toString() ?: "-") } } }
            }
        })
    }

    private val hidden = listOf<Any?>("Enter your code", "*", "*", "*", "*", "*")
    private val open = listOf<Any?>("Enter your code", "4", "8", "2", "1", "3")

    @Test
    fun digitsAsTheyAreTypedAndCleared() =
        reading { host ->
            setContent { RRMobileRoot { Code("code", "") } }
            read(host)
            onNodeWithTag("code").performClick()
            for (digit in "48213") {
                onNodeWithTag("code").performTextInput(digit.toString())
                read(host)
            }
            val full = read(host).find("code")
            assertEquals("*****", full.props["value"])
            assertEquals(hidden, full.texts())
            assertTrue(all(full).filter { it.props["text"] == "*" }.all { it.props["masked"] == true })
            onNodeWithTag("code").performTextClearance()
            assertEquals(listOf<Any?>("Enter your code", "-", "-", "-", "-", "-"), read(host).find("code").texts())
            assertNoneOf(host, "48213")
        }

    @Test
    fun aValueThatIsStillFadingOutAfterItWasCleared() =
        reading { host ->
            var value by mutableStateOf("48213")
            setContent {
                RRMobileRoot {
                    BasicTextField(value, { value = it }, Modifier.testTag("code").size(200.dp, 40.dp), decorationBox = {
                        AnimatedContent(value, transitionSpec = { EnterTransition.None togetherWith fadeOut(tween(1500)) }) { Text(it) }
                    })
                }
            }
            read(host)
            mainClock.autoAdvance = false
            value = ""
            repeat(12) {
                mainClock.advanceTimeBy(100)
                waitForIdle()
            }
            // The field was read as empty while the old text was on the screen.
            val cleared = host.roots.map { it.find("code") }.filter { it.props["value"] == "" }
            assertTrue(cleared.any { "*****" in it.texts() }, "read while fading: ${cleared.map { it.texts() }}")
            assertNoneOf(host, "48213")
        }

    @Test
    fun aValueInAnotherForm() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        BasicTextField("kqxw", {}, Modifier.testTag("upper"), decorationBox = { Text("KQXW") })
                        BasicTextField("4821", {}, Modifier.testTag("split"), decorationBox = { Text("48/21") })
                        BasicTextField("4821", {}, Modifier.testTag("half"), decorationBox = {
                            Row {
                                Text("48")
                                Text("21")
                            }
                        })
                        BasicTextField("48", {}, Modifier.testTag("sentence"), decorationBox = { Text("Age: 48.") })
                        BasicTextField("4821", {}, Modifier.testTag("longer"), decorationBox = { Text("+1 (48) 21-0") })
                        BasicTextField(rememberTextFieldState("4821"), Modifier.testTag("state"), decorator = { Text("4821") })
                    }
                }
            }
            val root = read(host)
            assertEquals(listOf<Any?>("****"), root.find("upper").texts())
            assertEquals(listOf<Any?>("*****"), root.find("split").texts())
            assertEquals(listOf<Any?>("**", "**"), root.find("half").texts())
            assertEquals(listOf<Any?>("**** ***"), root.find("sentence").texts())
            assertEquals(listOf<Any?>("** **** ****"), root.find("longer").texts())
            assertEquals(listOf<Any?>("****"), root.find("state").texts())
            assertNoneOf(host, "4821KQXW")
        }

    @Test
    fun whatTheAppWroteStays() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        BasicTextField("a", {}, Modifier.testTag("letter"), decorationBox = { inner ->
                            Column {
                                Text("Name")
                                inner()
                            }
                        })
                        BasicTextField(
                            "1000",
                            {},
                            Modifier.testTag("amount"),
                            decorationBox = { inner ->
                                Row {
                                    Text("USD")
                                    inner()
                                    Text(".00")
                                }
                            },
                        )
                        BasicTextField("", {}, Modifier.testTag("empty"), decorationBox = { inner ->
                            Box {
                                Text("Your name")
                                inner()
                            }
                        })
                    }
                }
            }
            val root = read(host)
            assertEquals(listOf<Any?>("Name"), root.find("letter").texts())
            assertEquals(listOf<Any?>("USD", ".00"), root.find("amount").texts())
            assertEquals(listOf<Any?>("Your name"), root.find("empty").texts())
        }

    @Test
    fun markersAndOptions() =
        reading(RecordOptions { maskAllInputs = false }) { host ->
            val password = KeyboardOptions(keyboardType = KeyboardType.NumberPassword)
            setContent {
                RRMobileRoot {
                    Column {
                        Code("open", "48213")
                        Code("pin", "56709", options = password)
                        Column(Modifier.rrUnmask()) { Code("pin_inside", "56709", options = password) }
                        Code("pin_shown", "48213", Modifier.rrUnmask(), password)
                    }
                }
            }
            val root = read(host)
            assertEquals(open, root.find("open").texts())
            // A password is masked whatever the options and the views around it say.
            assertEquals(hidden, root.find("pin").texts())
            assertEquals(hidden, root.find("pin_inside").texts())
            assertEquals(open, root.find("pin_shown").texts())
            assertNoneOf(host, "56709")
        }

    @Test
    fun aTextTheAppUnmaskedInsideTheField() =
        reading { host ->
            setContent {
                RRMobileRoot { BasicTextField("4821", {}, Modifier.testTag("own"), decorationBox = { Text("4821", Modifier.rrUnmask()) }) }
            }
            val field = read(host).find("own")
            assertEquals("****", field.props["value"])
            assertEquals(listOf<Any?>("4821"), field.texts())
        }

    /** The app's functions are written for a whole value: one that shows the last sign would show every box. */
    @Test
    fun theAppsMaskFunctionsAreNotCalledForAPart() {
        val given = ArrayList<String>()
        reading(
            RecordOptions {
                maskTextFn = { text, _ ->
                    given += text
                    text.takeLast(1)
                }
                maskInputFn = { text, _ -> "#".repeat(text.length) }
            },
        ) { host ->
            setContent { RRMobileRoot { Code("code", "48213") } }
            val field = read(host).find("code")
            assertEquals("#####", field.props["value"])
            assertEquals(hidden, field.texts())
            assertEquals(emptyList(), given)
        }
    }
}

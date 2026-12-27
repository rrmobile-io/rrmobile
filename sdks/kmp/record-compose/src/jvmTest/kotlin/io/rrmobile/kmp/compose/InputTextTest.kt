package io.rrmobile.kmp.compose

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.input.OutputTransformation
import androidx.compose.foundation.text.input.insert
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.material3.OutlinedSecureTextField
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SecureTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.text
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.input.PasswordVisualTransformation
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/**
 * What a text field says for a screen reader is not a text on the screen
 * (specs/platforms/android.md, "Inputs", rule 4). Material 3 1.5 says the typed text once more, on
 * a box between the prefix and the suffix.
 */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class InputTextTest {
    private class Host(
        override val options: RecordOptions = RecordOptions(),
    ) : ReaderHost {
        /** Every reading as JSON, and the last one's tree. */
        val readings = ArrayList<String>()
        lateinit var last: Wireframe

        override fun onReading(reading: Reading) {
            last = reading.root
            readings.add(Event(2, reading.root.toMap(isRoot = true), 0L).toJson())
        }

        override fun onReaderError(error: Throwable) = throw error
    }

    private fun reading(check: ComposeUiTest.(Host) -> Unit) =
        runComposeUiTest {
            val host = Host()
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
        return host.last
    }

    private fun all(root: Wireframe): List<Wireframe> = listOf(root) + root.children.flatMap { all(it) }

    private fun Wireframe.find(identifier: String): Wireframe = all(this).first { it.props["identifier"] == identifier }

    /** The input of the text field [identifier]: the field itself, or one inside it. */
    private fun Wireframe.inputIn(identifier: String): Wireframe = all(find(identifier)).single { it.type == "input" }

    private fun Wireframe.texts(): List<Any?> = all(this).filter { it.type == "text" }.map { it.props["text"] }

    /** No reading holds any of [secrets], and none of their beginnings of three signs or more, which typing passes. */
    private fun assertNowhere(
        host: Host,
        vararg secrets: String,
    ) {
        assertTrue(host.readings.isNotEmpty())
        for (reading in host.readings) {
            for (secret in secrets) {
                for (end in 3..secret.length) {
                    assertFalse(
                        reading.contains(secret.take(end)),
                        "${secret.take(end)} in $reading",
                    )
                }
            }
        }
    }

    private fun ComposeUiTest.type(
        host: Host,
        tag: String,
        text: String,
    ) {
        onNodeWithTag(tag).performClick()
        for (letter in text) {
            onNodeWithTag(tag).performTextInput(letter.toString())
            read(host)
        }
    }

    private val dollar: @Composable () -> Unit = { Text("USD") }
    private val cents: @Composable () -> Unit = { Text(".00") }

    @Composable
    private fun Filled(
        tag: String,
        start: String,
        prefix: Boolean,
        suffix: Boolean,
        modifier: Modifier = Modifier,
    ) {
        var value by remember { mutableStateOf(start) }
        TextField(
            value,
            { value = it },
            modifier.testTag(tag),
            label = { Text("Amount") },
            prefix = dollar.takeIf { prefix },
            suffix = cents.takeIf { suffix },
            supportingText = { Text("Before tax") },
        )
    }

    @Composable
    private fun Outlined(
        tag: String,
        start: String,
        prefix: Boolean,
        suffix: Boolean,
    ) {
        var value by remember { mutableStateOf(start) }
        OutlinedTextField(value, { value = it }, Modifier.testTag(tag), prefix = dollar.takeIf { prefix }, suffix = cents.takeIf { suffix })
    }

    @Test
    fun aValueBesideAPrefixOrASuffixIsMasked() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Filled("both", "kqxw1", prefix = true, suffix = true)
                        Filled("prefix", "kqxw2", prefix = true, suffix = false)
                        Filled("suffix", "kqxw3", prefix = false, suffix = true)
                        Outlined("outlined", "kqxw4", prefix = true, suffix = true)
                        TextField(rememberTextFieldState("kqxw5"), Modifier.testTag("state"), prefix = dollar, suffix = cents)
                        OutlinedTextField(rememberTextFieldState("kqxw6"), Modifier.testTag("state_outlined"), suffix = cents)
                    }
                }
            }
            val root = read(host)
            for (tag in listOf("both", "prefix", "suffix", "outlined", "state", "state_outlined")) {
                assertEquals("*****", root.inputIn(tag).props["value"], tag)
                assertEquals(true, root.inputIn(tag).props["masked"], tag)
            }
            assertNowhere(host, "kqxw")
            // What the app wrote around the value is still there.
            assertEquals(
                listOf(".00", "Amount", "Before tax", "USD"),
                root
                    .find("both")
                    .texts()
                    .map { it.toString() }
                    .sorted(),
            )
        }

    @Test
    fun whatIsTypedBesideAPrefixIsMasked() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Filled("filled", "", prefix = true, suffix = true)
                        Outlined("outlined", "", prefix = true, suffix = false)
                        TextField(rememberTextFieldState(), Modifier.testTag("state"), suffix = cents)
                    }
                }
            }
            read(host)
            type(host, "filled", "wvzjq")
            type(host, "outlined", "hzgkv")
            type(host, "state", "bxqfj")
            val root = read(host)
            for (tag in listOf("filled", "outlined", "state")) assertEquals("*****", root.inputIn(tag).props["value"], tag)
            assertNowhere(host, "wvzjq", "hzgkv", "bxqfj")
        }

    @Test
    fun aPasswordBesideAPrefixIsMasked() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        var value by remember { mutableStateOf("hunter2") }
                        TextField(
                            value,
                            { value = it },
                            Modifier.testTag("dots"),
                            visualTransformation = PasswordVisualTransformation(),
                            prefix = dollar,
                        )
                        SecureTextField(rememberTextFieldState("opensesame"), Modifier.testTag("secure"), prefix = dollar)
                        OutlinedSecureTextField(rememberTextFieldState("zvjgkqm"), Modifier.testTag("secure_outlined"), suffix = cents)
                    }
                }
            }
            val root = read(host)
            for (tag in listOf("dots", "secure", "secure_outlined")) {
                assertEquals("password", root.inputIn(tag).props["inputType"], tag)
                // Not even how long it is, a second time.
                assertEquals(listOf<Any?>(if (tag == "secure_outlined") ".00" else "USD"), root.find(tag).texts(), tag)
            }
            type(host, "secure", "wvzjq")
            assertNowhere(host, "hunter2", "opensesame", "zvjgkqm", "wvzjq")
        }

    @Test
    fun aValueTheFieldShowsInAnotherFormIsMasked() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    TextField(
                        rememberTextFieldState("2573911"),
                        Modifier.testTag("formatted"),
                        prefix = dollar,
                        outputTransformation = OutputTransformation { if (length > 3) insert(length - 3, "_") },
                    )
                }
            }
            read(host)
            assertNowhere(host, "2573911", "2573_911", "_911")
        }

    @Test
    fun anUnmaskedValueIsRecordedOnce() =
        reading { host ->
            setContent { RRMobileRoot { Filled("open", "kqxw1", prefix = true, suffix = true, modifier = Modifier.rrUnmask()) } }
            assertEquals("kqxw1", read(host).inputIn("open").props["value"])
            assertEquals(
                1,
                host.readings
                    .last()
                    .split("kqxw1")
                    .size - 1,
            )
        }

    @Test
    fun aTextThatIsOnlySaidInsideAFieldOfTheAppsOwn() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    BasicTextField("kqxw1", {}, Modifier.testTag("own"), decorationBox = { inner ->
                        Row {
                            Text("Code")
                            Box(Modifier.semantics { text = AnnotatedString("kqxw1") }) { inner() }
                        }
                    })
                }
            }
            assertEquals(listOf<Any?>("Code"), read(host).find("own").texts())
            assertNowhere(host, "kqxw1")
        }
}

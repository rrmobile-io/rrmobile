package io.rrmobile.android

import androidx.compose.foundation.layout.Box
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
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrUnmask
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * What a text field says for a screen reader is not a text on the screen
 * (specs/platforms/android.md, "Inputs", rule 4). Material 3 1.5 says the typed text once more, on
 * a box between the prefix and the suffix.
 */
@RunWith(AndroidJUnit4::class)
class InputTextTest : RecorderTest() {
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

    /** No event holds any of [secrets], and none of their beginnings of three signs or more, which typing passes. */
    private fun assertNowhere(vararg secrets: String) {
        assertTrue("events were recorded", events.size >= 2)
        for (event in events) {
            val json = event.toJson()
            for (secret in secrets) {
                for (end in 3..secret.length) {
                    assertFalse(
                        "${secret.take(end)} in $json",
                        json.contains(secret.take(end)),
                    )
                }
            }
        }
    }

    private fun type(
        tag: String,
        text: String,
    ) {
        rule.onNodeWithTag(tag).performClick()
        for (letter in text) {
            rule.onNodeWithTag(tag).performTextInput(letter.toString())
            rule.waitForIdle()
            Thread.sleep(70)
        }
    }

    @Test
    fun aValueBesideAPrefixOrASuffixIsMasked() {
        val all =
            snapshot("affixes") {
                Filled("both", "kqxw1", prefix = true, suffix = true)
                Filled("prefix", "kqxw2", prefix = true, suffix = false)
                Filled("suffix", "kqxw3", prefix = false, suffix = true)
                Outlined("outlined", "kqxw4", prefix = true, suffix = true)
                TextField(rememberTextFieldState("kqxw5"), Modifier.testTag("state"), prefix = dollar, suffix = cents)
                OutlinedTextField(rememberTextFieldState("kqxw6"), Modifier.testTag("state_outlined"), suffix = cents)
            }
        for (tag in listOf("both", "prefix", "suffix", "outlined", "state", "state_outlined")) {
            val input = all.tagged(tag)
            assertEquals(tag, "input", input["type"])
            assertEquals(tag, "*****", input["value"])
            assertEquals(tag, true, input["masked"])
        }
        assertNowhere("kqxw")
        // What the app wrote around the value is still there.
        val inside = flatten(all.tagged("both")).filter { it["type"] == "text" }.map { it["text"] }
        assertEquals(setOf("Amount", "USD", ".00", "Before tax"), inside.toSet())
        assertEquals(4, inside.size)
    }

    @Test
    fun whatIsTypedBesideAPrefixIsMasked() {
        show {
            Filled("filled", "", prefix = true, suffix = true)
            Outlined("outlined", "", prefix = true, suffix = false)
            TextField(rememberTextFieldState(), Modifier.testTag("state"), placeholder = { Text("None yet") }, suffix = cents)
        }
        record()
        type("filled", "wvzjq")
        type("outlined", "hzgkv")
        type("state", "bxqfj")
        settle()
        assertNowhere("wvzjq", "hzgkv", "bxqfj")
        assertEquals("*****", events.toList().incremental(5).last()["text"])
        assertReplayMatches("typed beside a prefix")
        assertNowhere("wvzjq", "hzgkv", "bxqfj")
    }

    @Test
    fun aPasswordBesideAPrefixIsMasked() {
        val all =
            snapshot("password affixes") {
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
        for (tag in listOf("dots", "secure", "secure_outlined")) {
            assertEquals(tag, "password", all.tagged(tag)["inputType"])
            // Not even how long it is, a second time.
            val texts = flatten(all.tagged(tag)).filter { it["type"] == "text" }.map { it["text"] }
            assertEquals(tag, listOf(if (tag == "secure_outlined") ".00" else "USD"), texts)
        }
        type("secure", "wvzjq")
        settle()
        assertNowhere("hunter2", "opensesame", "zvjgkqm", "wvzjq")
    }

    @Test
    fun aValueTheFieldShowsInAnotherFormIsMasked() {
        snapshot("formatted") {
            TextField(
                rememberTextFieldState("2573911"),
                Modifier.testTag("formatted"),
                prefix = dollar,
                outputTransformation = OutputTransformation { if (length > 3) insert(length - 3, "_") },
            )
        }
        assertNowhere("2573911", "2573_911", "_911")
    }

    @Test
    fun anUnmaskedValueIsRecordedOnce() {
        val all = snapshot("unmasked") { Filled("open", "kqxw1", prefix = true, suffix = true, modifier = Modifier.rrUnmask()) }
        assertEquals("kqxw1", all.tagged("open")["value"])
        assertEquals(1, events[1].toJson().split("kqxw1").size - 1)
    }

    @Test
    fun aTextThatIsOnlySaidInsideAFieldOfTheAppsOwn() {
        val all =
            snapshot("own field") {
                BasicTextField("kqxw1", {}, Modifier.testTag("own"), decorationBox = { inner ->
                    Row {
                        Text("Code")
                        Box(Modifier.semantics { text = AnnotatedString("kqxw1") }) { inner() }
                    }
                })
            }
        assertNowhere("kqxw1")
        assertEquals(listOf<Any?>("Code"), flatten(all.tagged("own")).filter { it["type"] == "text" }.map { it["text"] })
    }
}

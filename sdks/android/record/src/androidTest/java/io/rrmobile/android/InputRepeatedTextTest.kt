package io.rrmobile.android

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
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextClearance
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrUnmask
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.CopyOnWriteArrayList

/** A text inside a masked field that repeats what was typed is masked (specs/platforms/android.md, "Inputs", rule 5). */
@RunWith(AndroidJUnit4::class)
class InputRepeatedTextTest : RecorderTest() {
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

    /** Every text and value that any event holds, of whatever kind the event is. */
    private fun recorded(): List<String> {
        val found = ArrayList<String>()

        fun collect(
            value: Any?,
            key: String?,
        ) {
            when (value) {
                is Map<*, *> -> value.forEach { (name, item) -> collect(item, name.toString()) }
                is List<*> -> value.forEach { collect(it, key) }
                is String -> if (key == "text" || key == "value") found += value
            }
        }
        for (event in events) if (event.type != 4) collect(event.data, null)
        return found
    }

    private fun assertNoneOf(signs: String) {
        assertTrue("texts were recorded", recorded().isNotEmpty())
        assertEquals(emptyList<String>(), recorded().filter { text -> text.any { it in signs } })
    }

    private fun textsIn(
        all: List<Map<*, *>>,
        tag: String,
    ): List<Any?> = flatten(all.tagged(tag)).filter { it["type"] == "text" }.map { it["text"] }

    @Test
    fun aBoxForEachDigit() {
        val all = snapshot("digits") { Code("code", "48213") }
        assertEquals("*****", all.tagged("code")["value"])
        assertEquals(listOf("Enter your code", "*", "*", "*", "*", "*"), textsIn(all, "code"))
        val boxes = flatten(all.tagged("code")).filter { it["type"] == "text" && it["text"] == "*" }
        assertTrue(boxes.all { it["masked"] == true })
        assertNoneOf("48213")
    }

    @Test
    fun digitsAsTheyAreTypedAndCleared() {
        show { Code("code", "") }
        record()
        rule.onNodeWithTag("code").performClick()
        for (digit in "48213") {
            rule.onNodeWithTag("code").performTextInput(digit.toString())
            rule.waitForIdle()
            Thread.sleep(70)
        }
        settle()
        assertEquals(listOf("Enter your code", "*", "*", "*", "*", "*"), textsIn(latest(), "code"))
        rule.onNodeWithTag("code").performTextClearance()
        settle()
        assertEquals(listOf("Enter your code", "-", "-", "-", "-", "-"), textsIn(latest(), "code"))
        assertNoneOf("48213")
        assertReplayMatches("digits typed")
        assertNoneOf("48213")
    }

    private fun latest(): List<Map<*, *>> {
        val before = events.size
        RRMobile.takeFullSnapshot()
        waitFor("a full snapshot") { events.drop(before).any { it.type == 2 } }
        return latestSnapshot()
    }

    @Test
    fun aValueThatIsStillFadingOutAfterItWasCleared() {
        var value by mutableStateOf("48213")
        show {
            BasicTextField(value, { value = it }, Modifier.testTag("code").size(200.dp, 40.dp), decorationBox = {
                AnimatedContent(value, transitionSpec = { EnterTransition.None togetherWith fadeOut(tween(1500)) }) { Text(it) }
            })
        }
        record()
        rule.mainClock.autoAdvance = false
        rule.runOnUiThread { value = "" }
        repeat(12) {
            rule.mainClock.advanceTimeBy(100)
            Thread.sleep(40)
            RRMobile.takeFullSnapshot()
        }
        rule.mainClock.autoAdvance = true
        settle()
        // The field was read as empty while the old text was on the screen.
        val cleared =
            events.filter { it.type == 2 }.map { flatten(it.data["node"] as Map<*, *>) }.filter { it.tagged("code")["value"] == "" }
        assertTrue("read while fading", cleared.any { textsIn(it, "code").contains("*****") })
        assertNoneOf("48213")
    }

    @Test
    fun aValueInAnotherForm() {
        val all =
            snapshot("forms") {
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
        assertEquals(listOf("****"), textsIn(all, "upper"))
        assertEquals(listOf("*****"), textsIn(all, "split"))
        assertEquals(listOf("**", "**"), textsIn(all, "half"))
        assertEquals(listOf("**** ***"), textsIn(all, "sentence"))
        assertEquals(listOf("** **** ****"), textsIn(all, "longer"))
        assertEquals(listOf("****"), textsIn(all, "state"))
        assertNoneOf("4821KQXW")
    }

    @Test
    fun whatTheAppWroteStays() {
        val all =
            snapshot("labels") {
                BasicTextField("a", {}, Modifier.testTag("letter"), decorationBox = { inner ->
                    Column {
                        Text("Name")
                        inner()
                    }
                })
                BasicTextField("1000", {}, Modifier.testTag("amount"), decorationBox = { inner ->
                    Row {
                        Text("USD")
                        inner()
                        Text(".00")
                    }
                })
                BasicTextField("", {}, Modifier.testTag("empty"), decorationBox = { inner ->
                    Box {
                        Text("Your name")
                        inner()
                    }
                })
            }
        assertEquals(listOf("Name"), textsIn(all, "letter"))
        assertEquals(listOf("USD", ".00"), textsIn(all, "amount"))
        assertEquals(listOf("Your name"), textsIn(all, "empty"))
    }

    @Test
    fun markersAndOptions() {
        val password = KeyboardOptions(keyboardType = KeyboardType.NumberPassword)
        val all =
            snapshot("markers", RecordOptions { maskAllInputs = false }) {
                Code("open", "48213")
                Code("pin", "56709", options = password)
                Column(Modifier.rrUnmask()) { Code("pin_inside", "56709", options = password) }
                Code("pin_shown", "48213", Modifier.rrUnmask(), password)
            }
        val open = listOf("Enter your code", "4", "8", "2", "1", "3")
        val hidden = listOf("Enter your code", "*", "*", "*", "*", "*")
        assertEquals(open, textsIn(all, "open"))
        // A password is masked whatever the options and the views around it say.
        assertEquals(hidden, textsIn(all, "pin"))
        assertEquals(hidden, textsIn(all, "pin_inside"))
        assertEquals(open, textsIn(all, "pin_shown"))
        assertNoneOf("56709")
    }

    @Test
    fun aTextTheAppUnmaskedInsideTheField() {
        val all =
            snapshot("unmasked inside") {
                BasicTextField("4821", {}, Modifier.testTag("own"), decorationBox = { Text("4821", Modifier.rrUnmask()) })
            }
        assertEquals("****", all.tagged("own")["value"])
        assertEquals(listOf("4821"), textsIn(all, "own"))
    }

    /** The app's functions are written for a whole value: one that shows the last sign would show every box. */
    @Test
    fun theAppsMaskFunctionsAreNotCalledForAPart() {
        val given = CopyOnWriteArrayList<String>()
        val all =
            snapshot(
                "functions",
                RecordOptions {
                    maskTextFn = { text, _ ->
                        given += text
                        text.takeLast(1)
                    }
                    maskInputFn = { text, _ -> "#".repeat(text.length) }
                },
            ) {
                Code("code", "48213")
            }
        assertEquals("#####", all.tagged("code")["value"])
        assertEquals(listOf("Enter your code", "*", "*", "*", "*", "*"), textsIn(all, "code"))
        assertEquals(emptyList<String>(), given.toList())
    }
}

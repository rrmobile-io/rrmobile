package io.rrmobile.android

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.rememberTextFieldState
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
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.performClick
import androidx.compose.ui.test.performTextInput
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrBlock
import io.rrmobile.android.compose.rrIgnore
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** The input of a Compose text field is where its letters are (specs/platforms/android.md, "Inputs", rules 6 to 8). */
@RunWith(AndroidJUnit4::class)
class InputPlaceTest : RecorderTest() {
    private val open = RecordOptions { maskAllInputs = false }

    private fun Map<*, *>.number(key: String): Float = (this[key] as Number).toFloat()

    /** Where the input is in [field], with its size: x, y, width and height. */
    private fun place(field: Map<*, *>): List<Float> {
        fun find(
            node: Map<*, *>,
            x: Float,
            y: Float,
        ): List<Float>? {
            if (node["type"] == "input") return listOf(x, y, node.number("width"), node.number("height"))
            return (node["children"] as? List<*>).orEmpty().map { it as Map<*, *> }.firstNotNullOfOrNull {
                find(it, x + it.number("x"), y + it.number("y"))
            }
        }
        return find(field, 0f, 0f)!!
    }

    private fun assertPlace(
        name: String,
        field: Map<*, *>,
        x: Float,
        y: Float,
        height: Float,
    ) {
        val found = place(field)
        assertEquals("$name x", x, found[0], 1f)
        assertEquals("$name y", y, found[1], 1f)
        assertEquals("$name height", height, found[3], 1f)
    }

    /** How high the lines of the field are, in points. */
    private fun lines(tag: String): Float {
        val results = ArrayList<TextLayoutResult>()
        val node = rule.onNodeWithTag(tag, useUnmergedTree = true).fetchSemanticsNode()
        rule.runOnUiThread { node.config[SemanticsActions.GetTextLayoutResult].action!!(results) }
        return results.single().multiParagraph.height / rule.density.density
    }

    @Test
    fun materialFieldsHoldTheInputWhereTheLettersAre() {
        val label: @Composable () -> Unit = { Text("Label") }
        val icon: @Composable () -> Unit = { Spacer(Modifier.size(24.dp).background(Color.Red)) }
        val all =
            snapshot("material", open) {
                TextField("abc", {}, Modifier.testTag("filled"), label = label, singleLine = true)
                TextField("abc", {}, Modifier.testTag("bare"), singleLine = true)
                TextField("", {}, Modifier.testTag("empty"), placeholder = { Text("Type here") }, singleLine = true)
                TextField(rememberTextFieldState("abc"), Modifier.testTag("state"), label = { Text("Label") })
                OutlinedTextField("abc", {}, Modifier.testTag("outlined"), label = label, singleLine = true)
                OutlinedTextField("abc", {}, Modifier.testTag("icon"), leadingIcon = icon, singleLine = true)
                OutlinedTextField(rememberTextFieldState("abc"), Modifier.testTag("outlined_state"), label = { Text("Label") })
                TextField("abc", {}, Modifier.testTag("suffix"), suffix = { Text("kg") }, singleLine = true)
                TextField(rememberTextFieldState("abc"), Modifier.testTag("suffix_state"), suffix = { Text("kg") })
            }
        for (tag in listOf("filled", "bare", "empty", "state", "outlined", "icon", "outlined_state", "suffix", "suffix_state")) {
            val field = all.tagged(tag)
            assertEquals(tag, "view", field["type"])
            assertEquals(tag, 1, flatten(field).count { it["type"] == "input" })
        }
        assertPlace("filled", all.tagged("filled"), 16f, 24f, 24f)
        assertPlace("bare", all.tagged("bare"), 16f, 16f, 24f)
        assertPlace("empty", all.tagged("empty"), 16f, 16f, 24f)
        assertPlace("state", all.tagged("state"), 16f, 24f, 24f)
        // The label of an outlined field stands out above it, by half its height.
        assertPlace("outlined", all.tagged("outlined"), 16f, 24f, 24f)
        assertPlace("icon", all.tagged("icon"), 52f, 16f, 24f)
        assertPlace("outlined_state", all.tagged("outlined_state"), 16f, 24f, 24f)
        assertPlace("suffix", all.tagged("suffix"), 16f, 16f, 24f)
        assertPlace("suffix_state", all.tagged("suffix_state"), 16f, 16f, 24f)
        val texts = flatten(all.tagged("empty")).filter { it["type"] == "text" }.map { it["text"] }
        assertEquals(listOf("Type here"), texts)
    }

    @Test
    fun aFieldWithNothingButLettersIsTheInputAlone() {
        val all =
            snapshot("basic", open) {
                BasicTextField("abc", {}, Modifier.testTag("alone").width(200.dp), singleLine = true)
                BasicTextField(
                    rememberTextFieldState("abc"),
                    Modifier.testTag("state").width(200.dp),
                    lineLimits = TextFieldLineLimits.SingleLine,
                )
                BasicTextField("abc", {}, Modifier.testTag("high").width(200.dp).height(60.dp), singleLine = true)
                BasicTextField("a\nb", {}, Modifier.testTag("area").width(200.dp).height(60.dp))
                BasicTextField(
                    "abc",
                    {},
                    Modifier
                        .testTag("box")
                        .width(200.dp)
                        .background(Color.Yellow)
                        .padding(12.dp),
                    singleLine = true,
                )
            }
        for (tag in listOf("alone", "state", "high", "area")) {
            val field = all.tagged(tag)
            assertEquals(tag, "input", field["type"])
            assertEquals(tag, 200f, field.number("width"), 1f)
        }
        // One line is as high as its letters, where they are, and several have the room there is.
        assertEquals(lines("high"), all.tagged("high").number("height"), 1f)
        assertEquals(60f, all.tagged("area").number("height"), 1f)
        // A background is the view's, and the letters are inside its padding.
        val box = all.tagged("box")
        assertEquals("view", box["type"])
        assertEquals(box.toString(), "#ffff00", box.style()["backgroundColor"])
        assertPlace("box", box, 12f, 12f, lines("box"))
    }

    @Test
    fun theLettersAreOnTheirSideRightToLeft() {
        val all =
            snapshot("rtl", open) {
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                    OutlinedTextField(
                        "abc",
                        {},
                        Modifier.testTag("field").width(300.dp),
                        leadingIcon = { Spacer(Modifier.size(24.dp).background(Color.Red)) },
                        singleLine = true,
                    )
                }
            }
        // The icon is at the right: 16 points of padding at the left, and 52 at the right.
        val place = place(all.tagged("field"))
        assertEquals(16f, place[0], 1f)
        assertEquals(300f - 16f - 52f, place[2], 1f)
    }

    /** The field's own boxes show the value: there is no place where Compose draws it. */
    @Test
    fun aFieldThatShowsItsValueItsOwnWayIsTheInput() {
        val all =
            snapshot("own", open) {
                BasicTextField("42", {}, Modifier.testTag("code"), decorationBox = {
                    Row {
                        Text("4")
                        Text("2")
                    }
                })
            }
        val field = all.tagged("code")
        assertEquals("input", field["type"])
        assertEquals("42", field["value"])
    }

    @Test
    fun aBlockInsideTheFieldAroundTheLettersHidesTheInput() {
        val all =
            snapshot("blocked", open) {
                BasicTextField("kqxw", {}, Modifier.testTag("field"), decorationBox = { inner -> Box(Modifier.rrBlock()) { inner() } })
            }
        assertTrue(all.any { it["type"] == "placeholder" })
        assertFalse(events[1].toJson().contains("kqxw"))
    }

    @Test
    fun typingChangesTheInputInTheField() {
        var value by mutableStateOf("")
        val all =
            snapshot("typing", open) {
                TextField(value, { value = it }, Modifier.testTag("field"), label = { Text("Label") }, singleLine = true)
            }
        val id = flatten(all.tagged("field")).first { it["type"] == "input" }["id"]
        rule.onNodeWithTag("field").performClick()
        rule.onNodeWithTag("field").performTextInput("abc")
        settle()
        val typed = events.filter { it.type == 3 && it.data["source"] == 5 }
        assertEquals("abc", typed.last().data["text"])
        assertEquals(setOf(id), typed.map { it.data["id"] }.toSet())
        // The click gave it the focus.
        assertTrue(events.any { it.type == 3 && it.data["source"] == 2 && it.data["type"] == 5 && it.data["id"] == id })
    }

    @Test
    fun anIgnoredFieldStaysAsItWas() {
        var value by mutableStateOf("")
        snapshot("ignored", open) {
            TextField(
                value,
                { value = it },
                Modifier.testTag("field").rrIgnore(),
                supportingText = { Text("${value.length} of 20") },
                singleLine = true,
            )
        }
        rule.onNodeWithTag("field").performClick()
        rule.onNodeWithTag("field").performTextInput("kqxw")
        settle()
        val json = events.drop(2).joinToString { it.toJson() }
        assertFalse(json, json.contains("kqxw") || json.contains("4 of 20"))
        assertTrue("the focus is recorded", events.any { it.type == 3 && it.data["source"] == 2 && it.data["type"] == 5 })
    }
}

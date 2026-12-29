package io.rrmobile.android

import android.webkit.WebView
import android.widget.TextView
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.RangeSlider
import androidx.compose.material3.Slider
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.material3.TriStateCheckbox
import androidx.compose.material3.VerticalSlider
import androidx.compose.material3.rememberSliderState
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.paint
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.painter.ColorPainter
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrImageUrl
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Batch 4: inputs, controls, images, placeholders and scrolling views. */
@RunWith(AndroidJUnit4::class)
class ContentTest : RecorderTest() {
    // Inputs are masked unless an option says otherwise; these tests read the values.
    private val unmasked = RecordOptions { maskAllInputs = false }

    @Suppress("DEPRECATION") // Text fields made from a value and a callback are deprecated, and still in every app.
    @Test
    fun inputs() {
        val all =
            snapshot("inputs", unmasked) {
                TextField(
                    "abc",
                    {},
                    Modifier.testTag("email"),
                    label = { Text("Label") },
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                )
                OutlinedTextField("hunter2", {}, Modifier.testTag("password"), visualTransformation = PasswordVisualTransformation())
                BasicTextField("one\ntwo", {}, Modifier.testTag("area"))
                BasicTextField(
                    "q",
                    {},
                    Modifier.testTag("search"),
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                )
                BasicTextField(
                    "12",
                    {},
                    Modifier.testTag("number"),
                    singleLine = true,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                )
                BasicTextField("x", {}, Modifier.testTag("plain"), singleLine = true, enabled = false)
                BasicTextField(
                    rememberTextFieldState("555"),
                    Modifier.testTag("state"),
                    lineLimits = TextFieldLineLimits.SingleLine,
                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                )
            }
        val email = all.inputIn("email")
        assertEquals("email", email["inputType"])
        assertEquals("abc", email["value"])
        assertNull(email["masked"])
        // The label is an ordinary text beside the input, in the field.
        assertTrue(flatten(all.tagged("email")).any { it["type"] == "text" && it["text"] == "Label" })
        assertEquals(16f, email.style()["fontSize"])

        // A password is masked whatever the options say, and its real value is nowhere in the event.
        val password = all.inputIn("password")
        assertEquals("password", password["inputType"])
        assertEquals("*******", password["value"])
        assertEquals(true, password["masked"])
        assertFalse(events[1].toJson().contains("hunter2"))

        assertEquals("textarea", all.tagged("area")["inputType"])
        assertEquals("one\ntwo", all.tagged("area")["value"])
        assertEquals("search", all.tagged("search")["inputType"])
        assertEquals("number", all.tagged("number")["inputType"])
        assertEquals("text", all.tagged("plain")["inputType"])
        assertEquals(true, all.tagged("plain")["disabled"])
        assertEquals("tel", all.tagged("state")["inputType"])
        assertEquals("555", all.tagged("state")["value"])

        // What the return key does: what the app asked for, and otherwise done for a single line (feature spec 017, rule 43).
        assertEquals("search", all.tagged("search")["enterKey"])
        for (tag in listOf("number", "plain", "state")) assertEquals(tag, "done", all.tagged(tag)["enterKey"])
        assertEquals("done", email["enterKey"])
        assertNull(all.tagged("area")["enterKey"])
        assertNull(password["enterKey"])
    }

    @Suppress("DEPRECATION") // Sliders made from a value and a callback are deprecated, and still in every app.
    @OptIn(ExperimentalMaterial3Api::class)
    @Test
    fun controls() {
        val all =
            snapshot("controls") {
                Checkbox(true, {}, Modifier.testTag("checkbox"))
                TriStateCheckbox(ToggleableState.Indeterminate, {}, Modifier.testTag("tristate"))
                Switch(false, {}, Modifier.testTag("switch"), enabled = false)
                Switch(true, {}, Modifier.testTag("thumb_icon"), thumbContent = { Icon(ColorPainter(Color.Red), null) })
                RadioButton(true, {}, Modifier.testTag("radio"))
                Slider(4f, {}, Modifier.testTag("slider"), valueRange = 0f..10f, steps = 4)
                RangeSlider(2f..8f, {}, Modifier.testTag("range"), valueRange = 0f..10f)
                VerticalSlider(rememberSliderState(0.3f), {}, Modifier.testTag("vertical").height(200.dp))
                LinearProgressIndicator({ 0.4f }, Modifier.testTag("linear"))
                CircularProgressIndicator(Modifier.testTag("circular"))
                Row(Modifier.testTag("row").toggleable(true, role = Role.Checkbox) {}) {
                    Checkbox(true, null)
                    Text("Remember me")
                }
                Row(Modifier.testTag("switch_row").toggleable(true, role = Role.Switch) {}) {
                    Icon(ColorPainter(Color.Red), null)
                    Text("Wi-Fi")
                    Switch(true, null)
                }
                Row(Modifier.testTag("toggle").toggleable(false, role = Role.Checkbox) {}) {
                    Icon(ColorPainter(Color.Red), null)
                    Spacer(Modifier.size(8.dp))
                    Text("Bold")
                }
                Box(
                    Modifier
                        .testTag("swatch")
                        .size(32.dp)
                        .clip(CircleShape)
                        .background(Color.Red)
                        .border(2.dp, Color.Blue, CircleShape)
                        .selectable(true, role = Role.RadioButton) {},
                )
                Checkbox(true, null, Modifier.testTag("readonly"))
            }
        // A control keeps its type and value and holds what it shows (feature 002).
        val checkbox = all.tagged("checkbox")
        assertEquals("checkbox", checkbox["type"])
        assertEquals(true, checkbox["checked"])
        assertEquals(20f, checkbox["width"] as Float, 0.3f)
        val box = children(checkbox).single()
        assertEquals("image", box["type"])
        assertEquals(0f, box["x"])
        assertEquals(20f, box["width"] as Float, 0.3f)
        // The box in the theme's primary colour, and the tick.
        assertTrue(paths(box).any { it["fill"] == "#6750a4" })
        assertTrue(paths(box).any { it["stroke"] == "#ffffff" })

        // A state that is neither on nor off is recorded as off, and shows its dash.
        val tristate = all.tagged("tristate")
        assertEquals(false, tristate["checked"])
        assertTrue(paths(children(tristate).single()).isNotEmpty())

        // A switch is its track, and holds its thumb.
        val switch = all.tagged("switch")
        assertEquals("switch", switch["type"])
        assertEquals(false, switch["checked"])
        assertEquals(true, switch["disabled"])
        assertEquals(52f, switch["width"] as Float, 0.5f)
        assertTrue(switch.style().containsKey("borderWidth"))
        assertTrue(children(switch).isNotEmpty())
        assertTrue(flatten(all.tagged("thumb_icon")).drop(1).any { it["type"] == "image" })

        val radio = all.tagged("radio")
        assertEquals("radio", radio["type"])
        assertEquals(true, radio["checked"])
        assertEquals(2, paths(children(radio).single()).size)

        // A slider holds the drawing of its track, stop marks included, and its thumb.
        val slider = all.tagged("slider")
        assertEquals("slider", slider["type"])
        assertEquals(4f, slider["value"])
        assertEquals(0f, slider["min"])
        assertEquals(10f, slider["max"])
        val track = flatten(slider).single { it["type"] == "image" }
        assertTrue(paths(track).size >= 5)
        assertTrue(flatten(slider).drop(1).any { it.style().containsKey("backgroundColor") })

        // A slider with two ends: two sliders that each hold a thumb, and the track around them.
        val range = flatten(all.tagged("range"))
        val ends = range.filter { it["type"] == "slider" }
        assertEquals(2, ends.size)
        assertTrue(ends.all { children(it).isNotEmpty() })
        assertEquals(listOf(2f, 8f), ends.map { it["value"] })
        assertTrue(range.any { it["type"] == "image" && paths(it).isNotEmpty() })

        // A vertical slider draws its track upright.
        val vertical = flatten(all.tagged("vertical")).single { it["type"] == "slider" }
        val upright = flatten(vertical).single { it["type"] == "image" }
        assertTrue((upright["height"] as Float) > 150f)

        val linear = all.tagged("linear")
        assertEquals("progress", linear["type"])
        assertEquals(0.4f, linear["value"])
        assertEquals("linear", linear["shape"])
        assertTrue(paths(children(linear).single()).isNotEmpty())
        // An indicator that shows no amount holds what it draws too (decision 0018).
        val circular = all.tagged("circular")
        assertEquals("circular", circular["shape"])
        assertNull(circular["value"])
        assertTrue(flatten(circular).any { it["type"] == "image" && paths(it).isNotEmpty() })

        // A row that is the checkbox together with its label: the row is a view, the box is the checkbox.
        val row = all.tagged("row")
        assertEquals("view", row["type"])
        assertEquals(listOf("checkbox", "text"), children(row).map { it["type"] })
        assertEquals(true, children(row)[0]["checked"])
        assertEquals("image", children(children(row)[0]).single()["type"])
        val switchRow = all.tagged("switch_row")
        assertEquals(listOf("image", "text", "switch"), children(switchRow).map { it["type"] })

        // An icon, a spacer and a label: no part shows more than a picture, so the row is the control.
        val toggle = all.tagged("toggle")
        assertEquals("checkbox", toggle["type"])
        assertEquals(false, toggle["checked"])
        assertEquals(1, flatten(toggle).count { it["type"] == "checkbox" })
        assertTrue(flatten(toggle).any { it["text"] == "Bold" })

        // A swatch the app made selectable holds its colour, ring and shape.
        val swatch = all.tagged("swatch")
        assertEquals("radio", swatch["type"])
        assertNull(swatch["style"])
        val shown = children(swatch).single()
        assertEquals("view", shown["type"])
        assertEquals(32f, shown["width"] as Float, 0.3f)
        assertEquals("#ff0000", shown.style()["backgroundColor"])
        assertEquals("#0000ff", shown.style()["borderColor"])
        assertEquals(16f, shown.style()["borderRadius"] as Float, 0.2f)

        // A checkbox the user cannot change is what it shows.
        val readonly = all.tagged("readonly")
        assertEquals("image", readonly["type"])
        assertTrue(paths(readonly).isNotEmpty())
    }

    @Test
    fun imagesAndPlaceholders() {
        val all =
            snapshot("images") {
                Image(
                    ColorPainter(Color.Red),
                    null,
                    Modifier
                        .testTag("avatar")
                        .size(30.dp)
                        .clip(CircleShape)
                        .rrImageUrl("https://example.com/a.png"),
                    contentScale = ContentScale.Crop,
                )
                Image(ColorPainter(Color.Red), "A picture", Modifier.testTag("local").size(30.dp))
                Icon(ColorPainter(Color.Red), null, Modifier.testTag("icon"))
                Box(
                    Modifier
                        .testTag("banner")
                        .size(40.dp)
                        .paint(ColorPainter(Color.Blue), contentScale = ContentScale.FillBounds)
                        .rrImageUrl("https://example.com/b.png"),
                ) { Text("Sale") }
                Canvas(Modifier.testTag("canvas").padding(4.dp).size(20.dp)) { drawCircle(Color.Red) }
                AndroidView({ TextView(it).apply { text = "native" } }, Modifier.testTag("native"))
                AndroidView({ WebView(it) }, Modifier.testTag("web").size(50.dp))
            }
        val avatar = all.tagged("avatar")
        assertEquals("image", avatar["type"])
        assertEquals("https://example.com/a.png", avatar["src"])
        assertEquals("cover", avatar["fit"])
        assertEquals(15f, avatar.style()["borderRadius"] as Float, 0.2f)
        assertEquals(true, avatar.style()["clip"])
        assertNull(avatar["children"])

        // An image the app made itself has no address. The replay shows an empty box.
        val local = all.tagged("local")
        assertEquals("image", local["type"])
        assertNull(local["src"])
        assertNull(local["fit"])
        assertEquals("image", all.tagged("icon")["type"])
        assertEquals(24f, all.tagged("icon")["width"] as Float, 0.3f)

        // A picture behind a view's children is the view's first child.
        val banner = all.tagged("banner")
        assertEquals("view", banner["type"])
        assertEquals(listOf("image", "text"), children(banner).map { it["type"] })
        assertEquals("https://example.com/b.png", children(banner)[0]["src"])
        assertEquals("fill", children(banner)[0]["fit"])
        assertEquals(40f, children(banner)[0]["width"] as Float, 0.3f)

        // A drawing made in code is an image with its drawing, in the box it is drawn in.
        val canvas = all.tagged("canvas")
        assertEquals("image", canvas["type"])
        assertEquals("#ff0000", paths(canvas).single()["fill"])
        assertEquals(20f, canvas["width"] as Float, 0.3f)
        assertEquals(4f, canvas["x"] as Float, 0.3f)

        // An Android view inside Compose is recorded in its place, by the rules for views
        // (feature spec 007, rule 2): a text view is a text, with the composable's identifier.
        assertEquals("text", all.tagged("native")["type"])
        assertEquals("native", all.tagged("native")["text"])
        // A web view whose page is not recorded is content with no structure.
        assertEquals("placeholder", all.tagged("web")["type"])
        assertEquals("web", all.tagged("web")["label"])
    }

    @Test
    fun scrolling() {
        val all =
            snapshot("scrolling") {
                Column(
                    Modifier
                        .testTag("column")
                        .height(40.dp)
                        .width(80.dp)
                        .background(Color.Yellow)
                        .verticalScroll(rememberScrollState(30)),
                ) {
                    repeat(10) { Text("row $it", Modifier.testTag("row$it").height(20.dp)) }
                }
                Row(Modifier.testTag("strip").width(60.dp).horizontalScroll(rememberScrollState())) {
                    repeat(5) { Text("col $it", Modifier.width(40.dp)) }
                }
                LazyColumn(Modifier.testTag("lazy").height(30.dp)) { items(50) { Text("item $it", Modifier.height(20.dp)) } }
            }
        // A scrolling view says how far its content has moved, and its children sit in the content.
        val column = all.tagged("column")
        val density = events[0].data["rrmobile"].let { (it as Map<*, *>)["density"] as Float }
        assertEquals(30f / density, column["scrollY"] as Float, 0.1f)
        assertNull(column["scrollX"])
        assertEquals(40f, column["height"] as Float, 0.3f)
        assertEquals(true, column.style()["clip"])
        assertEquals("#ffff00", column.style()["backgroundColor"])
        assertEquals(10, children(column).size)
        assertEquals(0f, all.tagged("row0")["y"] as Float, 0.3f)
        // Each row is rounded to whole pixels, so nine of them are a little off 180.
        assertEquals(180f, all.tagged("row9")["y"] as Float, 3f)

        val strip = all.tagged("strip")
        assertEquals(0f, strip["scrollX"])
        assertNull(strip["scrollY"])
        assertEquals(5, children(strip).size)

        // A lazy list has no scroll position and only the items it has made.
        val lazy = all.tagged("lazy")
        assertNull(lazy["scrollY"])
        assertEquals(true, lazy.style()["clip"])
        assertTrue(children(lazy).size in 2..6)
    }
}

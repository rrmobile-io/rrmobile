package com.example.rrmobile

import android.webkit.WebView
import android.widget.TextView
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.input.TextFieldLineLimits
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Checkbox
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Slider
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextField
import androidx.compose.material3.TriStateCheckbox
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
    private val unmasked = RecordOptions(maskAllInputs = false)

    @Suppress("DEPRECATION") // Text fields made from a value and a callback are deprecated, and still in every app.
    @Test
    fun inputs() {
        val all = snapshot("inputs", unmasked) {
            TextField("abc", {}, Modifier.testTag("email"), label = { Text("Label") }, singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email))
            OutlinedTextField("hunter2", {}, Modifier.testTag("password"), visualTransformation = PasswordVisualTransformation())
            BasicTextField("one\ntwo", {}, Modifier.testTag("area"))
            BasicTextField("q", {}, Modifier.testTag("search"), singleLine = true, keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search))
            BasicTextField("12", {}, Modifier.testTag("number"), singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal))
            BasicTextField("x", {}, Modifier.testTag("plain"), singleLine = true, enabled = false)
            BasicTextField(rememberTextFieldState("555"), Modifier.testTag("state"), lineLimits = TextFieldLineLimits.SingleLine, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone))
        }
        val email = all.tagged("email")
        assertEquals("input", email["type"])
        assertEquals("email", email["inputType"])
        assertEquals("abc", email["value"])
        assertNull(email["masked"])
        // The label is an ordinary text inside the input.
        assertTrue(flatten(email).any { it["type"] == "text" && it["text"] == "Label" })
        assertEquals(16f, email.style()["fontSize"])

        // A password is masked whatever the options say, and its real value is nowhere in the event.
        val password = all.tagged("password")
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
    }

    @Suppress("DEPRECATION")
    @Test
    fun controls() {
        val all = snapshot("controls") {
            Checkbox(true, {}, Modifier.testTag("checkbox"))
            TriStateCheckbox(ToggleableState.Indeterminate, {}, Modifier.testTag("tristate"))
            Switch(false, {}, Modifier.testTag("switch"), enabled = false)
            RadioButton(true, {}, Modifier.testTag("radio"))
            Slider(3f, {}, Modifier.testTag("slider"), valueRange = 0f..10f)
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
        }
        // A control is one wireframe with the box the control is drawn in, and nothing inside it.
        val checkbox = all.tagged("checkbox")
        assertEquals("checkbox", checkbox["type"])
        assertEquals(true, checkbox["checked"])
        assertEquals(20f, checkbox["width"] as Float, 0.3f)
        assertNull(checkbox["children"])
        assertEquals(false, all.tagged("tristate")["checked"])

        val switch = all.tagged("switch")
        assertEquals("switch", switch["type"])
        assertEquals(false, switch["checked"])
        assertEquals(true, switch["disabled"])
        assertEquals(52f, switch["width"] as Float, 0.5f)
        assertNull(switch["children"])
        assertNull(switch["style"])

        assertEquals("radio", all.tagged("radio")["type"])
        assertEquals(true, all.tagged("radio")["checked"])

        val slider = all.tagged("slider")
        assertEquals("slider", slider["type"])
        assertEquals(3f, slider["value"])
        assertEquals(0f, slider["min"])
        assertEquals(10f, slider["max"])
        assertNull(slider["children"])

        val linear = all.tagged("linear")
        assertEquals("progress", linear["type"])
        assertEquals(0.4f, linear["value"])
        assertEquals("linear", linear["shape"])
        val circular = all.tagged("circular")
        assertEquals("circular", circular["shape"])
        assertNull(circular["value"])

        // A row that is the checkbox together with its label: the row is a view, the box is the checkbox.
        val row = all.tagged("row")
        assertEquals("view", row["type"])
        assertEquals(listOf("checkbox", "text"), children(row).map { it["type"] })
        assertEquals(true, children(row)[0]["checked"])
        val switchRow = all.tagged("switch_row")
        assertEquals(listOf("image", "text", "switch"), children(switchRow).map { it["type"] })
    }

    @Test
    fun imagesAndPlaceholders() {
        val all = snapshot("images") {
            Image(ColorPainter(Color.Red), null, Modifier.testTag("avatar").size(30.dp).clip(CircleShape).rrImageUrl("https://example.com/a.png"), contentScale = ContentScale.Crop)
            Image(ColorPainter(Color.Red), "A picture", Modifier.testTag("local").size(30.dp))
            Icon(ColorPainter(Color.Red), null, Modifier.testTag("icon"))
            Box(Modifier.testTag("banner").size(40.dp).paint(ColorPainter(Color.Blue), contentScale = ContentScale.FillBounds).rrImageUrl("https://example.com/b.png")) { Text("Sale") }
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

        val canvas = all.tagged("canvas")
        assertEquals("placeholder", canvas["type"])
        assertEquals("drawing", canvas["label"])
        assertEquals(20f, canvas["width"] as Float, 0.3f)
        assertEquals(4f, canvas["x"] as Float, 0.3f)

        assertEquals("placeholder", all.tagged("native")["type"])
        assertEquals("view", all.tagged("native")["label"])
        assertEquals("web", all.tagged("web")["label"])
        assertFalse(events[1].toJson().contains("\"text\":\"native\""))
    }

    @Test
    fun scrolling() {
        val all = snapshot("scrolling") {
            Column(Modifier.testTag("column").height(40.dp).width(80.dp).background(Color.Yellow).verticalScroll(rememberScrollState(30))) {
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

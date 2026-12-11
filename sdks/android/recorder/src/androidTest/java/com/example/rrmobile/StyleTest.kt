package com.example.rrmobile

import android.app.Application
import android.util.Log
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.rotate
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.v2.createComposeRule
import androidx.compose.ui.text.LinkAnnotation
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.withLink
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** Batch 3: the style of views and texts. */
@RunWith(AndroidJUnit4::class)
class StyleTest {
    @get:Rule
    val rule = createComposeRule()

    private val application =
        InstrumentationRegistry.getInstrumentation().targetContext.applicationContext as Application
    private val errors = CopyOnWriteArrayList<Throwable>()
    private var stop: StopHandle? = null

    @After
    fun stopRecording() {
        stop?.invoke()
    }

    /** Shows [content], records it and returns every wireframe of the full snapshot. */
    private fun snapshot(name: String, content: @Composable () -> Unit): List<Map<*, *>> {
        rule.setContent { MaterialTheme { Column(Modifier.testTag("screen")) { content() } } }
        rule.waitForIdle()
        val events = CopyOnWriteArrayList<Event>()
        val latch = CountDownLatch(2)
        rule.runOnUiThread {
            stop = RRMobile.record(application, RecordOptions(errorHandler = { errors += it })) { event, _ ->
                events += event
                latch.countDown()
            }
        }
        assertTrue("no snapshot; errors: $errors", latch.await(5, TimeUnit.SECONDS))
        assertEquals(emptyList<Throwable>(), errors.toList())
        val json = events[1].toJson()
        json.chunked(3000).forEachIndexed { index, part -> Log.i("rrmobile-test", "$name[$index] $part") }
        return flatten(events[1].data["node"] as Map<*, *>)
    }

    @Test
    fun backgroundsBordersAndShapes() {
        val all = snapshot("shapes") {
            Box(Modifier.testTag("solid").size(20.dp).background(Color.Red, RoundedCornerShape(4.dp)))
            Box(Modifier.testTag("translucent").size(20.dp).background(Color(0x800000FF)))
            Box(Modifier.testTag("corners").size(40.dp).background(Color.Red, RoundedCornerShape(topStart = 8.dp, bottomEnd = 2.dp)))
            Box(Modifier.testTag("border").size(20.dp).border(2.dp, Color.Green, CircleShape))
            Box(Modifier.testTag("clip").size(20.dp).clip(RoundedCornerShape(6.dp)).alpha(0.5f))
            Box(Modifier.testTag("plain").size(20.dp))
        }
        assertEquals(mapOf("backgroundColor" to "#ff0000", "borderRadius" to 4f), all.tagged("solid")["style"])
        assertEquals(mapOf("backgroundColor" to "#0000ff80"), all.tagged("translucent")["style"])
        assertEquals(listOf(8f, 0f, 2f, 0f), all.tagged("corners").style()["borderRadius"])
        val border = all.tagged("border").style()
        assertEquals(2f, border["borderWidth"])
        assertEquals("#00ff00", border["borderColor"])
        assertEquals(10f, border["borderRadius"] as Float, 0.2f)
        assertEquals(mapOf("opacity" to 0.5f, "borderRadius" to 6f, "clip" to true), all.tagged("clip")["style"])
        assertNull(all.tagged("plain")["style"])
    }

    @Test
    fun gradientsShadowsAndTransforms() {
        val all = snapshot("effects") {
            Box(Modifier.testTag("linear").size(20.dp).background(Brush.horizontalGradient(listOf(Color.Red, Color.Blue))))
            Box(Modifier.testTag("radial").size(20.dp).background(Brush.radialGradient(0f to Color.Red, 0.25f to Color.Green, 1f to Color.Blue)))
            Box(Modifier.testTag("sweep").size(20.dp).background(Brush.sweepGradient(listOf(Color.Green, Color.Blue))))
            Box(Modifier.testTag("shadow").size(20.dp).shadow(4.dp, RoundedCornerShape(4.dp)))
            Box(Modifier.testTag("rotated").padding(start = 30.dp).size(20.dp).rotate(30f).background(Color.Red)) {
                Box(Modifier.testTag("in_rotated").padding(5.dp).size(4.dp))
            }
            Box(Modifier.testTag("block").size(20.dp).graphicsLayer { rotationZ = 10f; scaleX = 2f; alpha = 0.3f })
            // The background is drawn before the layer, so it is not rotated: two wireframes.
            Box(Modifier.testTag("outside").size(20.dp).background(Color.Red).rotate(45f).testTag("unused"))
        }
        val linear = all.tagged("linear").style()["backgroundGradient"] as Map<*, *>
        assertEquals("linear", linear["type"])
        assertEquals(listOf(0f, 0f), linear["from"])
        assertEquals(listOf(1f, 0f), linear["to"])
        assertEquals(
            listOf(mapOf("offset" to 0f, "color" to "#ff0000"), mapOf("offset" to 1f, "color" to "#0000ff")),
            linear["stops"],
        )
        val radial = all.tagged("radial").style()["backgroundGradient"] as Map<*, *>
        assertEquals("radial", radial["type"])
        assertEquals(listOf(0.5f, 0.5f), radial["center"])
        assertEquals(10f, radial["radius"] as Float, 0.2f)
        assertEquals(listOf(0f, 0.25f, 1f), (radial["stops"] as List<*>).map { (it as Map<*, *>)["offset"] })
        assertEquals(mapOf("backgroundColor" to "#00ff00"), all.tagged("sweep")["style"])
        assertEquals(mapOf("borderRadius" to 4f, "clip" to true, "elevation" to 4f), all.tagged("shadow")["style"])

        // A rotated view keeps the position and size it has before the rotation, and so does what is inside it.
        val rotated = all.tagged("rotated")
        assertEquals(30f, rotated["x"] as Float, 0.3f)
        assertEquals(20f, rotated["width"] as Float, 0.3f)
        assertEquals(mapOf("rotation" to 30f), rotated.style()["transform"])
        assertEquals("#ff0000", rotated.style()["backgroundColor"])
        val inRotated = all.tagged("in_rotated")
        assertEquals(0f, inRotated["x"] as Float, 0.3f)
        assertEquals(14f, inRotated["width"] as Float, 0.6f)

        val block = all.tagged("block").style()
        assertEquals(0.3f, block["opacity"])
        assertEquals(mapOf("rotation" to 10f, "scaleX" to 2f), block["transform"])

        val outside = all.tagged("outside")
        assertEquals(mapOf("transform" to mapOf("rotation" to 45f)), outside["style"])
        val wrapper = all.single { children(it).any { child -> child === outside } }
        assertEquals(mapOf("backgroundColor" to "#ff0000"), wrapper["style"])
        assertEquals(outside["width"], wrapper["width"])
    }

    @Test
    fun materialComponents() {
        val all = snapshot("material") {
            Surface(
                Modifier.testTag("surface"),
                shape = RoundedCornerShape(8.dp),
                color = Color.Yellow,
                shadowElevation = 3.dp,
                border = BorderStroke(1.dp, Color.Black),
            ) { Text("In surface") }
            Button(onClick = {}, Modifier.testTag("button")) { Text("Pay now") }
            Box(Modifier.testTag("ring").background(Color.Black).padding(4.dp).background(Color.White).size(20.dp))
        }
        // A surface is one wireframe, although Compose draws it in two boxes of the same size.
        val surface = all.tagged("surface")
        assertEquals(
            mapOf(
                "backgroundColor" to "#ffff00",
                "borderWidth" to 1f,
                "borderColor" to "#000000",
                "borderRadius" to 8f,
                "clip" to true,
                "elevation" to 3f,
            ),
            surface["style"],
        )
        assertEquals("In surface", children(surface).single()["text"])

        // A button is 48 points high to be easy to touch, and draws a 40 point pill inside that.
        val button = all.tagged("button")
        assertEquals(40f, button["height"] as Float, 0.5f)
        assertEquals(20f, button.style()["borderRadius"] as Float, 0.3f)
        assertTrue(button.style()["backgroundColor"] is String)
        val label = flatten(button).single { it["text"] == "Pay now" }
        assertEquals("#ffffff", label.style()["color"])
        assertEquals(500, label.style()["fontWeight"])

        // Two backgrounds in two boxes of one view: two nested wireframes.
        val inner = all.tagged("ring")
        assertEquals("#ffffff", inner.style()["backgroundColor"])
        assertEquals(20f, inner["width"] as Float, 0.3f)
        assertEquals(4f, inner["x"] as Float, 0.3f)
        val outer = all.single { children(it).any { child -> child === inner } }
        assertEquals("#000000", outer.style()["backgroundColor"])
        assertEquals(28f, outer["width"] as Float, 0.7f)
    }

    @Test
    fun textStyleLineBreaksAndSpans() {
        val all = snapshot("text") {
            Text(
                "Styled",
                Modifier.testTag("styled"),
                color = Color.Magenta,
                fontSize = 20.sp,
                fontWeight = FontWeight.Bold,
                fontStyle = FontStyle.Italic,
                fontFamily = FontFamily.Monospace,
                textAlign = TextAlign.Center,
                lineHeight = 30.sp,
                textDecoration = TextDecoration.Underline,
            )
            Text("one two three four five six seven", Modifier.testTag("wrapped").width(80.dp))
            Text(
                buildAnnotatedString {
                    append("plain ")
                    withStyle(SpanStyle(fontWeight = FontWeight.Bold, color = Color.Red, background = Color.Yellow)) { append("bold") }
                    append(" ")
                    withLink(LinkAnnotation.Url("https://example.com")) { append("link") }
                },
                Modifier.testTag("spans"),
            )
            Text("On a chip", Modifier.testTag("chip").background(Color.Blue, CircleShape).padding(8.dp), color = Color.White)
            // Not Material's Text, which always sets a line height.
            BasicText("Defaults", Modifier.testTag("defaults"), style = TextStyle(fontSize = 14.sp, color = Color.Black))
        }
        assertEquals(
            mapOf(
                "color" to "#ff00ff",
                "fontSize" to 20f,
                "fontWeight" to 700,
                "fontStyle" to "italic",
                "fontFamily" to "monospace",
                "textDecoration" to "underline",
                "textAlign" to "center",
                "lineHeight" to 30f,
            ),
            all.tagged("styled")["style"],
        )

        val wrapped = all.tagged("wrapped")
        val text = wrapped["text"] as String
        val breaks = wrapped["lineBreaks"] as List<*>
        assertTrue("breaks: $breaks", breaks.size >= 2)
        // Every line after the first begins at the start of a word.
        for (offset in breaks) assertEquals(' ', text[(offset as Int) - 1])

        val spans = all.tagged("spans")["spans"] as List<*>
        assertEquals(
            mapOf("start" to 6, "end" to 10, "style" to mapOf("color" to "#ff0000", "fontWeight" to 700, "backgroundColor" to "#ffff00")),
            spans[0],
        )
        // A link is one span, with the look Material gives a link.
        assertEquals(2, spans.size)
        val link = spans[1] as Map<*, *>
        assertEquals(11, link["start"])
        assertEquals(15, link["end"])
        assertEquals(true, link["link"])
        assertEquals("underline", (link["style"] as Map<*, *>)["textDecoration"])

        // A text with a background around its padding: a view with the background, and the text inside it.
        val chip = all.tagged("chip")
        assertEquals("text", chip["type"])
        assertEquals("#ffffff", chip.style()["color"])
        assertNull(chip.style()["backgroundColor"])
        assertEquals(8f, chip["x"] as Float, 0.3f)
        val pill = all.single { children(it).any { child -> child === chip } }
        assertEquals("view", pill["type"])
        assertEquals("#0000ff", pill.style()["backgroundColor"])

        // Values that equal the format's defaults are left out.
        assertNull(all.tagged("defaults")["style"])
    }

    private fun List<Map<*, *>>.tagged(tag: String): Map<*, *> = single { it["identifier"] == tag }

    private fun Map<*, *>.style(): Map<*, *> = this["style"] as? Map<*, *> ?: emptyMap<Any, Any>()

    @Suppress("UNCHECKED_CAST")
    private fun children(wireframe: Map<*, *>): List<Map<*, *>> =
        (wireframe["children"] as? List<Map<*, *>>).orEmpty()

    private fun flatten(wireframe: Map<*, *>): List<Map<*, *>> =
        listOf(wireframe) + children(wireframe).flatMap { flatten(it) }
}

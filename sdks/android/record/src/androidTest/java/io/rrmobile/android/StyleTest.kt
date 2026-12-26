package io.rrmobile.android

import android.app.Application
import android.util.Log
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.GenericShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.foundation.text.selection.SelectionContainer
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
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.toRect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.painter.ColorPainter
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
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
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withLink
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import java.util.concurrent.CopyOnWriteArrayList
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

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
    private fun snapshot(
        name: String,
        content: @Composable () -> Unit,
    ): List<Map<*, *>> {
        rule.setContent { MaterialTheme { Column(Modifier.testTag("screen")) { content() } } }
        rule.waitForIdle()
        val events = CopyOnWriteArrayList<Event>()
        val latch = CountDownLatch(2)
        rule.runOnUiThread {
            stop =
                RRMobile.record(application, RecordOptions { errorHandler = { errors += it } }) { event, _ ->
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
        val all =
            snapshot("shapes") {
                Box(Modifier.testTag("solid").size(20.dp).background(Color.Red, RoundedCornerShape(4.dp)))
                Box(Modifier.testTag("translucent").size(20.dp).background(Color(0x800000FF)))
                Box(Modifier.testTag("corners").size(40.dp).background(Color.Red, RoundedCornerShape(topStart = 8.dp, bottomEnd = 2.dp)))
                Box(Modifier.testTag("border").size(20.dp).border(2.dp, Color.Green, CircleShape))
                Box(
                    Modifier
                        .testTag("clip")
                        .size(20.dp)
                        .clip(RoundedCornerShape(6.dp))
                        .alpha(0.5f),
                )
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
    fun clipShapesDrawnAsPathsAndPlacedLayers() {
        // A rounded rectangle added to a path: over the whole box, and over its middle half, the way
        // Material's carousels mask their items.
        val whole = GenericShape { size, _ -> addRoundRect(RoundRect(size.toRect(), CornerRadius(size.width / 5f))) }
        val middle =
            GenericShape { size, _ ->
                addRoundRect(RoundRect(Rect(size.width / 4f, 0f, size.width * 3f / 4f, size.height), CornerRadius(size.height / 4f)))
            }
        val triangle =
            GenericShape { size, _ ->
                moveTo(size.width / 2f, 0f)
                lineTo(size.width, size.height)
                lineTo(0f, size.height)
                close()
            }
        val all =
            snapshot("paths") {
                Box(
                    Modifier
                        .testTag("whole")
                        .size(30.dp)
                        .clip(whole)
                        .background(Color.Red),
                )
                Box(
                    Modifier
                        .size(40.dp, 20.dp)
                        .clip(middle)
                        .background(Color.Blue)
                        .testTag("middle"),
                ) {
                    Box(Modifier.testTag("inside").size(40.dp, 20.dp).background(Color.Green))
                }
                Box(
                    Modifier
                        .testTag("triangle")
                        .size(20.dp)
                        .clip(triangle)
                        .background(Color.Red),
                )
                Image(ColorPainter(Color.Red), null, Modifier.size(40.dp, 20.dp).clip(middle).testTag("picture"))
                // A layout modifier that places what is inside it in a graphics layer of its own.
                Box(
                    Modifier
                        .size(20.dp)
                        .layout { measurable, constraints ->
                            val placeable = measurable.measure(constraints)
                            layout(placeable.width, placeable.height) {
                                placeable.placeWithLayer(0, 0) {
                                    clip = true
                                    shape = RoundedCornerShape(7.dp)
                                    alpha = 0.5f
                                }
                            }
                        }.background(Color.Yellow)
                        .testTag("placed"),
                )
            }
        assertEquals(mapOf("backgroundColor" to "#ff0000", "borderRadius" to 6f, "clip" to true), all.tagged("whole")["style"])

        // The clip leaves the middle half: the box is that half, and what it holds stays in place.
        val middleBox = all.tagged("middle")
        assertEquals(mapOf("backgroundColor" to "#0000ff", "borderRadius" to 5f, "clip" to true), middleBox["style"])
        assertEquals(10f, middleBox["x"] as Float, 0.3f)
        assertEquals(20f, middleBox["width"] as Float, 0.3f)
        assertEquals(20f, middleBox["height"] as Float, 0.3f)
        val inside = all.tagged("inside")
        assertEquals(-10f, inside["x"] as Float, 0.3f)
        assertEquals(40f, inside["width"] as Float, 0.3f)

        // Any other path is a rectangle.
        assertEquals(mapOf("backgroundColor" to "#ff0000", "clip" to true), all.tagged("triangle")["style"])
        assertEquals(20f, all.tagged("triangle")["width"] as Float, 0.3f)

        // A picture keeps its size, in a view that is the part the clip leaves.
        val picture = all.tagged("picture")
        assertEquals("image", picture["type"])
        assertEquals(40f, picture["width"] as Float, 0.3f)
        assertEquals(-10f, picture["x"] as Float, 0.3f)
        val frame = all.single { wireframe -> children(wireframe).any { it === picture } }
        assertEquals(mapOf("borderRadius" to 5f, "clip" to true), frame["style"])
        assertEquals(20f, frame["width"] as Float, 0.3f)

        assertEquals(
            mapOf("backgroundColor" to "#ffff00", "opacity" to 0.5f, "borderRadius" to 7f, "clip" to true),
            all.tagged("placed")["style"],
        )
    }

    @Test
    fun gradientsShadowsAndTransforms() {
        val all =
            snapshot("effects") {
                Box(Modifier.testTag("linear").size(20.dp).background(Brush.horizontalGradient(listOf(Color.Red, Color.Blue))))
                Box(
                    Modifier
                        .testTag("radial")
                        .size(20.dp)
                        .background(Brush.radialGradient(0f to Color.Red, 0.25f to Color.Green, 1f to Color.Blue)),
                )
                Box(Modifier.testTag("sweep").size(20.dp).background(Brush.sweepGradient(listOf(Color.Green, Color.Blue))))
                Box(Modifier.testTag("shadow").size(20.dp).shadow(4.dp, RoundedCornerShape(4.dp)))
                Box(
                    Modifier
                        .testTag("rotated")
                        .padding(start = 30.dp)
                        .size(20.dp)
                        .rotate(30f)
                        .background(Color.Red),
                ) {
                    Box(Modifier.testTag("in_rotated").padding(5.dp).size(4.dp))
                }
                Box(
                    Modifier.testTag("block").size(20.dp).graphicsLayer {
                        rotationZ = 10f
                        scaleX = 2f
                        alpha = 0.3f
                    },
                )
                // The background is drawn before the layer, so it is not rotated: two wireframes.
                Box(
                    Modifier
                        .testTag("outside")
                        .size(20.dp)
                        .background(Color.Red)
                        .rotate(45f)
                        .testTag("unused"),
                )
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
        val all =
            snapshot("material") {
                Surface(
                    Modifier.testTag("surface"),
                    shape = RoundedCornerShape(8.dp),
                    color = Color.Yellow,
                    shadowElevation = 3.dp,
                    border = BorderStroke(1.dp, Color.Black),
                ) { Text("In surface") }
                Button(onClick = {}, Modifier.testTag("button")) { Text("Pay now") }
                Box(
                    Modifier
                        .testTag("ring")
                        .background(Color.Black)
                        .padding(4.dp)
                        .background(Color.White)
                        .size(20.dp),
                )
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
    fun aTextSizedToFitHasTheSizeItWasDrawnAt() {
        val fit = TextAutoSize.StepBased(minFontSize = 8.sp, maxFontSize = 40.sp, stepSize = 1.sp)
        val all =
            snapshot("fit") {
                Column {
                    Box(Modifier.width(300.dp).height(56.dp)) {
                        Text("Sized to fit", Modifier.testTag("wide"), maxLines = 1, autoSize = fit)
                    }
                    Box(Modifier.width(120.dp).height(56.dp)) {
                        Text("Sized to fit", Modifier.testTag("narrow"), maxLines = 1, autoSize = fit)
                    }
                    Box(Modifier.width(120.dp).height(120.dp)) {
                        Text("Sized to fit a box of some lines", Modifier.testTag("lines"), autoSize = fit)
                    }
                    SelectionContainer {
                        Box(Modifier.width(120.dp).height(56.dp)) {
                            Text("Sized to fit", Modifier.testTag("selectable"), maxLines = 1, autoSize = fit)
                        }
                    }
                    Text("Big", Modifier.testTag("big"), fontSize = 40.sp, lineHeight = 24.sp)
                    Text("Usual", Modifier.testTag("usual"), fontSize = 20.sp, lineHeight = 30.sp)
                }
            }

        fun style(id: String): Map<*, *> = all.tagged(id)["style"] as Map<*, *>

        fun number(
            id: String,
            name: String,
        ): Double = (style(id)[name] as Number).toDouble()

        // The style of each of these says 16, the size of the theme's body text.
        assertEquals(40.0, number("wide", "fontSize"), 0.01)
        val narrow = number("narrow", "fontSize")
        assertTrue("narrow: $narrow", narrow > 16.0 && narrow < 40.0)
        assertEquals(narrow, number("selectable", "fontSize"), 0.01)
        val lines = number("lines", "fontSize")
        assertTrue("lines: $lines", lines > 16.0 && lines < 40.0)

        // One line is as high on the screen as its letters, not the 24 its style asks for.
        for (id in listOf("wide", "narrow", "selectable", "big")) {
            val height = (all.tagged(id)["height"] as Number).toDouble()
            assertEquals(id, height, number(id, "lineHeight"), 0.11)
        }
        assertTrue(number("wide", "lineHeight") > 40.0)
        // Lines between the first and the last keep the distance the style asks for.
        assertEquals(24.0, number("lines", "lineHeight"), 0.01)
        assertEquals(30.0, number("usual", "lineHeight"), 0.01)
    }

    @Test
    fun aTextTheDeviceCutShortIsRecordedAsShown() {
        val long = "The court sneaker returns in full-grain leather with a stitched cupsole, a padded collar and waxed cotton laces."
        val styled =
            buildAnnotatedString {
                append("The court ")
                withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append("sneaker") }
                append(" returns in full-grain leather with a stitched ")
                withStyle(SpanStyle(fontStyle = FontStyle.Italic)) { append("cupsole, a padded collar") }
                append(" and waxed cotton laces.")
            }
        val all =
            snapshot("cut") {
                Column(Modifier.width(300.dp)) {
                    Text(long, Modifier.testTag("end"), maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text(long, Modifier.testTag("start"), maxLines = 1, overflow = TextOverflow.StartEllipsis)
                    Text(long, Modifier.testTag("middle"), maxLines = 1, overflow = TextOverflow.MiddleEllipsis)
                    Text(long, Modifier.testTag("two"), maxLines = 2, overflow = TextOverflow.Ellipsis)
                    Text(long, Modifier.testTag("unwrapped"), softWrap = false, overflow = TextOverflow.Ellipsis)
                    Text(long, Modifier.testTag("clipped"), softWrap = false, overflow = TextOverflow.Clip)
                    Text(long, Modifier.testTag("stopped"), maxLines = 2, overflow = TextOverflow.Clip)
                    Text(long, Modifier.testTag("spilling"), softWrap = false, overflow = TextOverflow.Visible)
                    Text(styled, Modifier.testTag("styled"), maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text("Short", Modifier.testTag("short"), maxLines = 1, overflow = TextOverflow.Ellipsis)
                    Text(
                        "Ask the shop at customer.care@example.com first",
                        Modifier.testTag("contact"),
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                    )
                }
            }

        fun text(id: String) = all.tagged(id)["text"] as String
        val dots = "\u2026"

        // An ellipsis at the end, at the start and in the middle. The rest is the app's text.
        for (id in listOf("end", "unwrapped")) {
            val shown = text(id)
            assertTrue("$id: $shown", shown.endsWith(dots) && shown.length in 20..60 && long.startsWith(shown.dropLast(1)))
            // One line, and the SDK read it: an empty list.
            assertEquals(id, emptyList<Int>(), all.tagged(id)["lineBreaks"])
            assertNull(id, all.tagged(id).style()["clip"])
        }
        val start = text("start")
        assertTrue("start: $start", start.startsWith(dots) && start.length in 20..60 && long.endsWith(start.drop(1)))
        val middle = text("middle")
        val (head, tail) = middle.split(dots).let { it[0] to it[1] }
        assertTrue(
            "middle: $middle",
            middle.length in 20..60 && head.length > 5 && tail.length > 5 && long.startsWith(head) && long.endsWith(tail),
        )

        // Two lines, the second with an ellipsis. Its line break is where the second line began.
        val two = text("two")
        assertTrue("two: $two", two.endsWith(dots) && two.length in 50..100 && long.startsWith(two.dropLast(1)))
        val breaks = all.tagged("two")["lineBreaks"] as List<*>
        assertEquals(1, breaks.size)
        assertTrue("two: $breaks", (breaks[0] as Int) in 20..(two.length - 10))

        // A text that is cut at the edge of its box keeps its letters and is clipped there.
        assertEquals(long, text("clipped"))
        assertEquals(true, all.tagged("clipped").style()["clip"])
        assertEquals(long, text("spilling"))
        assertNull(all.tagged("spilling").style()["clip"])
        // One that may have two lines stops after the second, with nothing in place of the rest.
        val stopped = text("stopped")
        assertTrue("stopped: $stopped", stopped.length in 50..100 && long.startsWith(stopped) && !stopped.contains(dots))

        // Spans keep to what was shown: the bold word, and nothing for the italic words that were cut.
        val shownStyled = text("styled")
        assertTrue("styled: $shownStyled", shownStyled.endsWith(dots) && shownStyled.length in 20..60)
        assertEquals(
            listOf(mapOf("start" to 10, "end" to 17, "style" to mapOf("fontWeight" to 700))),
            all.tagged("styled")["spans"],
        )

        // A text that fits is as the app wrote it.
        assertEquals("Short", text("short"))
        // A pattern is matched against the whole text, also where the screen showed only its beginning.
        assertEquals(true, all.tagged("contact")["masked"])
        assertTrue(text("contact"), !text("contact").contains("customer"))
    }

    @Test
    fun letterSpacingInPoints() {
        var fontScale = 1f
        val all =
            snapshot("spacing") {
                fontScale = LocalDensity.current.fontScale
                Text("Wide", Modifier.testTag("wide"), letterSpacing = 6.sp)
                Text("Em", Modifier.testTag("em"), fontSize = 20.sp, letterSpacing = 0.1.em)
                BasicText("None", Modifier.testTag("none"), style = TextStyle(letterSpacing = 0.sp))
                Text(
                    buildAnnotatedString {
                        append("Tight ")
                        withStyle(SpanStyle(fontSize = 10.sp, letterSpacing = 0.5.em)) { append("loose") }
                    },
                    Modifier.testTag("part"),
                    letterSpacing = (-0.25).sp,
                )
            }

        fun spacing(id: String) = (all.tagged(id).style()["letterSpacing"] as Number).toDouble()

        assertEquals(6.0 * fontScale, spacing("wide"), 0.01)
        // An em is the text's font size.
        assertEquals(2.0 * fontScale, spacing("em"), 0.01)
        assertNull(all.tagged("none").style()["letterSpacing"])
        assertEquals(-0.25 * fontScale, spacing("part"), 0.01)
        // In a span, an em is the span's own font size.
        val span = (all.tagged("part")["spans"] as List<*>).single() as Map<*, *>
        assertEquals(5.0 * fontScale, ((span["style"] as Map<*, *>)["letterSpacing"] as Number).toDouble(), 0.01)
    }

    @Test
    fun aTextFilledWithAGradient() {
        val all =
            snapshot("gradient") {
                Column(Modifier.width(300.dp)) {
                    Text(
                        "Linear",
                        Modifier.testTag("linear"),
                        style = TextStyle(brush = Brush.linearGradient(listOf(Color.Red, Color.Blue))),
                    )
                    Text(
                        "Radial",
                        Modifier.testTag("radial"),
                        style = TextStyle(brush = Brush.radialGradient(listOf(Color.Red, Color.Blue))),
                    )
                    Text(
                        "Fixed",
                        Modifier.testTag("fixed").width(300.dp),
                        style = TextStyle(brush = Brush.horizontalGradient(listOf(Color.Green, Color.Blue))),
                    )
                    Text(
                        "Sweep",
                        Modifier.testTag("sweep"),
                        style = TextStyle(brush = Brush.sweepGradient(listOf(Color.Green, Color.Blue))),
                    )
                    Text(
                        buildAnnotatedString {
                            append("Only ")
                            withStyle(SpanStyle(brush = Brush.linearGradient(listOf(Color.Red, Color.Blue)))) { append("this") }
                        },
                        Modifier.testTag("part"),
                    )
                }
            }

        fun gradient(id: String) = all.tagged(id).style()["colorGradient"] as Map<*, *>

        fun numbers(value: Any?) = (value as List<*>).map { (it as Number).toDouble() }

        val linear = gradient("linear")
        assertEquals("linear", linear["type"])
        assertEquals(listOf("#ff0000", "#0000ff"), (linear["stops"] as List<*>).map { (it as Map<*, *>)["color"] })
        // Compose spreads it over the area the text was laid out in, which is the text's box.
        assertEquals(listOf(0.0, 0.0), numbers(linear["from"]))
        assertEquals(listOf(1.0, 1.0), numbers(linear["to"]))
        assertNull(all.tagged("linear").style()["color"])

        val radial = gradient("radial")
        assertEquals("radial", radial["type"])
        assertEquals(listOf(0.5, 0.5), numbers(radial["center"]))
        // Its default radius reaches the nearer edge: half the height of one line.
        assertEquals((all.tagged("radial")["height"] as Number).toDouble() / 2, (radial["radius"] as Number).toDouble(), 0.11)

        // Across a box made wider than the text, from its left edge to its right.
        assertEquals(listOf(0.0, 0.0), numbers(gradient("fixed")["from"]))
        assertEquals(listOf(1.0, 0.0), numbers(gradient("fixed")["to"]))

        // A sweep, and a gradient in a span, keep their first color.
        assertEquals("#00ff00", all.tagged("sweep").style()["color"])
        assertNull(all.tagged("sweep").style()["colorGradient"])
        val span = (all.tagged("part")["spans"] as List<*>).single() as Map<*, *>
        assertEquals(mapOf("color" to "#ff0000"), span["style"])
    }

    @Test
    fun aShadowBehindTheLettersOfAText() {
        var density = 1f
        val all =
            snapshot("shadow") {
                density = LocalDensity.current.density
                Text(
                    "Drop shadow",
                    Modifier.testTag("drop"),
                    style = TextStyle(shadow = Shadow(color = Color.Red, offset = Offset(4f, 8f), blurRadius = 8f)),
                )
                Text(
                    "Sharp shadow",
                    Modifier.testTag("sharp"),
                    style = TextStyle(shadow = Shadow(color = Color.Blue, offset = Offset(4f, 0f), blurRadius = 0f)),
                )
                Text(
                    buildAnnotatedString {
                        append("Only ")
                        withStyle(SpanStyle(shadow = Shadow(color = Color.Green, blurRadius = 4f))) { append("this") }
                    },
                    Modifier.testTag("part"),
                )
                Text("No shadow", Modifier.testTag("none"), style = TextStyle(shadow = Shadow.None))
            }

        fun tenth(value: Float) = Math.round(value * 10f) / 10f

        val drop = all.tagged("drop").style()["textShadow"] as Map<*, *>
        assertEquals("#ff0000", drop["color"])
        assertEquals(tenth(4f / density), drop["offsetX"])
        assertEquals(tenth(8f / density), drop["offsetY"])
        // Twice the standard deviation Android blurs a radius of 8 pixels with.
        assertEquals(tenth(2f * (0.57735f * 8f + 0.5f) / density), drop["blur"])

        assertEquals(mapOf("color" to "#0000ff", "offsetX" to tenth(4f / density), "blur" to 0f), all.tagged("sharp").style()["textShadow"])
        assertNull(all.tagged("part").style()["textShadow"])
        val span = (all.tagged("part")["spans"] as List<*>).single() as Map<*, *>
        assertEquals(5 to 9, span["start"] to span["end"])
        assertEquals("#00ff00", ((span["style"] as Map<*, *>)["textShadow"] as Map<*, *>)["color"])
        assertNull(all.tagged("none").style()["textShadow"])
    }

    @Test
    fun textStyleLineBreaksAndSpans() {
        val all =
            snapshot("text") {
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
                // These do not wrap: the screen shows one line, and two for the newline.
                Text("one two three four five six seven eight nine ten", Modifier.testTag("unwrapped").width(80.dp), softWrap = false)
                Text("one two three four five\nsix seven eight nine ten", Modifier.testTag("newline").width(80.dp), softWrap = false)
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
                // Material's body style, which MaterialTheme gives every Text.
                "letterSpacing" to 0.5f,
            ),
            all.tagged("styled")["style"],
        )

        val wrapped = all.tagged("wrapped")
        val text = wrapped["text"] as String
        val breaks = wrapped["lineBreaks"] as List<*>
        assertTrue("breaks: $breaks", breaks.size >= 2)
        // Every line after the first begins at the start of a word.
        for (offset in breaks) assertEquals(' ', text[(offset as Int) - 1])

        // A text that does not wrap is on one line, which an empty list says.
        assertEquals(emptyList<Int>(), all.tagged("unwrapped")["lineBreaks"])
        assertEquals(listOf(24), all.tagged("newline")["lineBreaks"])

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
    private fun children(wireframe: Map<*, *>): List<Map<*, *>> = (wireframe["children"] as? List<Map<*, *>>).orEmpty()

    private fun flatten(wireframe: Map<*, *>): List<Map<*, *>> = listOf(wireframe) + children(wireframe).flatMap { flatten(it) }
}

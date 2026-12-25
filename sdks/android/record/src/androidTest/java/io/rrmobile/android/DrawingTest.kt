package io.rrmobile.android

import android.graphics.Bitmap
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.material3.CircularWavyProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3ExpressiveApi
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.LinearWavyProgressIndicator
import androidx.compose.material3.LoadingIndicator
import androidx.compose.material3.Text
import androidx.compose.runtime.mutableStateOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithCache
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrBlock
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Feature 003: drawings made in code. */
@RunWith(AndroidJUnit4::class)
class DrawingTest : RecorderTest() {
    private val pixels = Bitmap.createBitmap(4, 4, Bitmap.Config.ARGB_8888).asImageBitmap()

    @Test
    fun shapesBecomePaths() {
        val all =
            snapshot("shapes") {
                Canvas(Modifier.testTag("canvas").size(40.dp)) {
                    drawRect(Color.Red, size = Size(20.dp.toPx(), 10.dp.toPx()))
                    drawCircle(
                        Color.Blue,
                        radius = 10.dp.toPx(),
                        center = Offset(30.dp.toPx(), 30.dp.toPx()),
                        style = Stroke(width = 2.dp.toPx()),
                    )
                    drawRoundRect(Color.Green.copy(alpha = 0.5f), Offset(0f, 20.dp.toPx()), Size(10.dp.toPx(), 10.dp.toPx()))
                    drawCircle(Color.Transparent)
                    drawPath(
                        Path().apply {
                            moveTo(0f, 0f)
                            lineTo(10f, 0f)
                            lineTo(0f, 10f)
                            close()
                        },
                        Brush.linearGradient(listOf(Color.Yellow, Color.Black)),
                    )
                }
                HorizontalDivider(Modifier.testTag("divider").width(100.dp), color = Color.Gray)
            }
        val canvas = all.tagged("canvas")
        assertEquals("image", canvas["type"])
        val vector = canvas["vector"] as Map<*, *>
        assertEquals(40f, vector["width"] as Float, 0.1f)
        assertEquals(40f, vector["height"] as Float, 0.1f)
        val paths = paths(canvas)
        // The transparent circle is left out.
        assertEquals(4, paths.size)
        assertEquals("M0 0L20 0L20 10L0 10Z", paths[0]["d"])
        assertEquals("#ff0000", paths[0]["fill"])
        assertNull(paths[0]["stroke"])
        assertEquals("#0000ff", paths[1]["stroke"])
        assertEquals(2f, paths[1]["strokeWidth"] as Float, 0.01f)
        assertNull(paths[1]["fill"])
        assertTrue((paths[1]["d"] as String).contains("A10 10 0"))
        assertEquals("#00ff0080", paths[2]["fill"])
        // A gradient is its first colour.
        assertEquals("#ffff00", paths[3]["fill"])

        // A divider is a line.
        val divider = all.tagged("divider")
        assertEquals("image", divider["type"])
        val line = paths(divider).single()
        assertEquals("#888888", line["stroke"])
        assertTrue((line["d"] as String).startsWith("M0 "))
    }

    @Test
    fun movesTurnsAndClips() {
        val all =
            snapshot("transforms") {
                Canvas(Modifier.testTag("canvas").size(40.dp)) {
                    translate(left = 10.dp.toPx(), top = 5.dp.toPx()) { drawRect(Color.Red, size = Size(4.dp.toPx(), 4.dp.toPx())) }
                    rotate(90f, pivot = Offset.Zero) { drawRect(Color.Blue, size = Size(4.dp.toPx(), 4.dp.toPx())) }
                    clipRect(right = 20.dp.toPx(), bottom = 20.dp.toPx()) { drawCircle(Color.Green) }
                }
            }
        val canvas = all.tagged("canvas")
        val groups = groups(canvas)
        val moved = groups.first { it["transform"] != null }
        assertEquals(listOf(1f, 0f, 0f, 1f, 10f, 5f), moved["transform"])
        val turned = groups.filter { it["transform"] != null }[1]["transform"] as List<*>
        assertEquals(0f, turned[0] as Float, 0.001f)
        assertEquals(1f, turned[1] as Float, 0.001f)
        assertEquals(-1f, turned[2] as Float, 0.001f)
        val clipped = groups.single { it["clip"] != null }
        assertEquals("M0 0L20 0L20 20L0 20Z", clipped["clip"])
        assertEquals("#00ff00", paths(mapOf("vector" to mapOf("children" to listOf(clipped)))).single()["fill"])
    }

    @Test
    fun behindAndOverChildren() {
        val all =
            snapshot("layers") {
                Box(Modifier.testTag("behind").size(40.dp).drawBehind { drawRect(Color.Red) }) { Text("A") }
                Box(
                    Modifier.testTag("over").size(40.dp).drawWithContent {
                        drawContent()
                        drawLine(Color.Blue, Offset.Zero, Offset(size.width, size.height))
                    },
                ) { Text("B") }
                Box(
                    Modifier.testTag("cached").size(40.dp).drawWithCache {
                        val path =
                            Path().apply {
                                moveTo(0f, 0f)
                                lineTo(size.width, 0f)
                            }
                        onDrawBehind { drawPath(path, Color.Green, style = Stroke(4f)) }
                    },
                ) { Text("C") }
            }
        val behind = all.tagged("behind")
        assertEquals("view", behind["type"])
        assertEquals(listOf("image", "text"), children(behind).map { it["type"] })
        assertEquals("#ff0000", paths(children(behind)[0]).single()["fill"])
        assertEquals(40f, children(behind)[0]["width"] as Float, 0.3f)

        val over = all.tagged("over")
        assertEquals(listOf("text", "image"), children(over).map { it["type"] })
        assertEquals("#0000ff", paths(children(over)[1]).single()["stroke"])

        val cached = all.tagged("cached")
        assertEquals(listOf("image", "text"), children(cached).map { it["type"] })
        assertEquals("#00ff00", paths(children(cached)[0]).single()["stroke"])
    }

    @Test
    fun whatCannotBeRecorded() {
        val all =
            snapshot("unrecordable") {
                val measurer = rememberTextMeasurer()
                Canvas(Modifier.testTag("pixels").size(40.dp)) {
                    drawImage(pixels)
                    drawText(measurer, "Hi")
                }
                // Path data longer than a drawing may hold.
                Canvas(Modifier.testTag("large").fillMaxWidth().size(40.dp)) {
                    for (i in 0 until 800) drawRect(Color.Red, Offset(i.toFloat(), i.toFloat()), Size(1.5f, 1.5f))
                }
                // A view with children keeps them and leaves the drawing out.
                Box(Modifier.testTag("text_over").size(40.dp).drawBehind { drawImage(pixels) }) { Text("D") }
                Box(Modifier.testTag("blocked").size(40.dp).rrBlock()) {
                    Canvas(Modifier.testTag("inside").size(20.dp)) { drawRect(Color.Red) }
                }
                // Asking for a graphics layer works on the screen and fails off it.
                Box(
                    Modifier.testTag("fails").size(20.dp).drawWithCache {
                        obtainGraphicsLayer()
                        onDrawBehind { drawRect(Color.Red) }
                    },
                )
            }
        val pixels = all.tagged("pixels")
        assertEquals("placeholder", pixels["type"])
        assertEquals("drawing", pixels["label"])
        assertEquals("placeholder", all.tagged("large")["type"])
        assertEquals("drawing", all.tagged("large")["label"])
        assertEquals(listOf("text"), children(all.tagged("text_over")).map { it["type"] })

        // A blocked view is a placeholder and nothing else, its tag included.
        assertEquals("placeholder", all.single { it["label"] == "blocked" }["type"])
        assertFalse(all.any { it["identifier"] == "inside" })

        // Drawing code that fails is skipped, and recording goes on.
        assertTrue(all.none { it["identifier"] == "fails" && it["type"] == "image" })
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    @Test
    fun aDrawingThatChanges() {
        val color = mutableStateOf(Color.Red)
        show { Canvas(Modifier.testTag("canvas").size(20.dp)) { drawRect(color.value) } }
        record()
        val mark = events.size
        color.value = Color.Blue
        settle()
        assertTrue(since(mark).any { it.type == 3 && it.data["source"] == 0 })
        assertReplayMatches("a drawing that changes")
    }

    @OptIn(ExperimentalMaterial3ExpressiveApi::class)
    @Test
    fun libraryDrawingInsideProgressIndicators() {
        val all =
            snapshot("library_progress") {
                LinearWavyProgressIndicator({ 0.4f }, Modifier.testTag("wavy").width(200.dp))
                CircularWavyProgressIndicator({ 0.4f }, Modifier.testTag("round_wavy"))
                LoadingIndicator(Modifier.testTag("loading"))
            }
        // Material draws its wavy indicators with a drawing node of its own, which is run as drawing code.
        for (tag in listOf("wavy", "round_wavy", "loading")) {
            val indicator = all.tagged(tag)
            assertEquals(tag, "progress", indicator["type"])
            assertTrue(tag, flatten(indicator).any { it["type"] == "image" && paths(it).isNotEmpty() })
        }
        assertEquals(0.4f, all.tagged("wavy")["value"] as Float, 0.01f)
        assertEquals("circular", all.tagged("round_wavy")["shape"])
        assertNull(all.tagged("loading")["value"])
    }
}

package io.rrmobile.kmp.compose

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicSecureTextField
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.Checkbox
import androidx.compose.material3.Icon
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.path
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Popup
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.Differ
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** The acceptance checks of feature spec 013 that one screen on the desktop can show. */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class ReaderTest {
    private class Host(
        override val options: RecordOptions = RecordOptions(),
    ) : ReaderHost {
        val readings = ArrayList<Reading>()
        val errors = ArrayList<Throwable>()

        override fun onReading(reading: Reading) {
            readings.add(reading)
        }

        override fun onReaderError(error: Throwable) {
            errors.add(error)
        }
    }

    /** Runs [check] with a recording that wants readings, as `RRMobile.record` makes one. */
    private fun reading(
        options: RecordOptions = RecordOptions(),
        check: ComposeUiTest.(Host) -> Unit,
    ) = runComposeUiTest {
        val host = Host(options)
        RecorderBridge.setHost(host)
        try {
            check(host)
            assertEquals(emptyList(), host.errors.map { it.toString() })
        } finally {
            RecorderBridge.setHost(null)
        }
    }

    private fun ComposeUiTest.read(host: Host): Wireframe {
        waitForIdle()
        mainClock.advanceTimeBy(400)
        waitForIdle()
        return host.readings.last().root
    }

    private fun all(root: Wireframe): List<Wireframe> = listOf(root) + root.children.flatMap { all(it) }

    private fun Wireframe.find(identifier: String): Wireframe = all(this).first { it.props["identifier"] == identifier }

    private fun json(root: Wireframe): String = Event(2, root.toMap(isRoot = true), 0L).toJson()

    @Test
    fun aTextAButtonAndATextFieldInDrawingOrder() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Text("Hello")
                        Button(onClick = {}, modifier = Modifier.testTag("buy")) { Text("Buy now") }
                        BasicTextField(value = "Lyon", onValueChange = {}, modifier = Modifier.testTag("city"))
                    }
                }
            }
            val root = read(host)
            assertEquals("root", root.type)
            assertFalse(host.readings.last().limited)
            val kinds =
                all(root).filter { it.type != "view" && it.type != "root" }.map { it.type to (it.props["text"] ?: it.props["value"]) }
            assertEquals(listOf<Pair<String, Any?>>("text" to "Hello", "text" to "Buy now", "input" to "****"), kinds)
            val button = root.find("buy")
            assertEquals("view", button.type)
            assertNotNull(button.style["backgroundColor"])
            assertNotNull(button.style["borderRadius"])
            val input = root.find("city")
            assertEquals("text", input.props["inputType"])
            assertEquals(true, input.props["masked"])
        }

    @Test
    fun aTextThatChangesIsOneTextChangeAndNothingElseIsNothing() =
        reading { host ->
            var count by mutableStateOf(1)
            var other by mutableStateOf(0)
            setContent {
                RRMobileRoot {
                    Column {
                        Text("Total: $count", modifier = Modifier.testTag("total"))
                        Text("Still")
                        Box(Modifier.size((10 + 0 * other).dp))
                    }
                }
            }
            val first = read(host)
            other = 1
            val same = read(host)
            assertFalse(Differ.diff(first, same).hasUiChange)
            count = 2
            val second = read(host)
            val changes = Differ.diff(first, second)
            assertEquals(listOf<Map<String, Any?>>(mapOf("id" to first.find("total").id, "value" to "Total: 2")), changes.texts)
            assertTrue(changes.adds.isEmpty() && changes.removes.isEmpty())
            // The new digit is not as wide as the old one, and in a test the window is as wide as
            // what it holds: nothing but a width may change with the text.
            for (change in changes.attributes) assertEquals(setOf("width"), (change["attributes"] as Map<*, *>).keys)
        }

    @Test
    fun aPasswordNeverLeavesTheReader() =
        reading(RecordOptions { maskAllInputs = false }) { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        BasicSecureTextField(state = rememberTextFieldState("hunter2"), modifier = Modifier.testTag("secret"))
                        // Dots on the screen, and nothing that says it is a password.
                        BasicTextField(
                            value = "opensesame",
                            onValueChange = {},
                            visualTransformation = PasswordVisualTransformation(),
                            modifier = Modifier.testTag("dots"),
                        )
                        BasicTextField(value = "Lyon", onValueChange = {}, modifier = Modifier.testTag("city"))
                    }
                }
            }
            val root = read(host)
            val secret = root.find("secret")
            assertEquals("password", secret.props["inputType"])
            assertEquals("*******", secret.props["value"])
            assertEquals("Lyon", root.find("city").props["value"])
            assertFalse(json(root).contains("hunter2"))
            assertEquals("password", root.find("dots").props["inputType"])
            assertEquals("**********", root.find("dots").props["value"])
            assertFalse(json(root).contains("opensesame"))
        }

    @Test
    fun aBlockedNodeIsAPlaceholderAndItsDrawingCodeIsNotRun() =
        reading { host ->
            var drawnForTheScreen = 0
            setContent {
                RRMobileRoot {
                    Box(
                        Modifier
                            .size(80.dp)
                            .testTag("card")
                            .rrBlock()
                            .drawBehind { drawnForTheScreen++ },
                    ) {
                        Text("4111 1111 1111 1111")
                    }
                }
            }
            waitForIdle()
            val before = drawnForTheScreen
            val root = read(host)
            val card = all(root).single { it.type == "placeholder" }
            assertEquals("blocked", card.props["label"])
            assertEquals(80.0, card.width)
            assertTrue(card.children.isEmpty())
            assertFalse(json(root).contains("4111"))
            assertEquals(before, drawnForTheScreen)
        }

    @Test
    fun masksByMarkerAndUnmasksInside() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column(Modifier.rrMask()) {
                        Text("Secret", modifier = Modifier.testTag("a"))
                        Text("Open", modifier = Modifier.testTag("b").rrUnmask())
                    }
                }
            }
            val root = read(host)
            assertEquals("******", root.find("a").props["text"])
            assertEquals(true, root.find("a").props["masked"])
            assertEquals("Open", root.find("b").props["text"])
            assertNull(root.find("b").props["masked"])
        }

    @Test
    fun aBackgroundAGradientABorderAndAPaddingAreBoxes() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Box(
                            Modifier
                                .testTag("outer")
                                .background(Color.Red)
                                .padding(4.dp)
                                .background(Brush.horizontalGradient(listOf(Color.Blue, Color.White)), RoundedCornerShape(8.dp))
                                .size(40.dp),
                        )
                    }
                }
            }
            val root = read(host)
            val inner = root.find("outer")
            assertEquals(40.0, inner.width)
            assertEquals(8.0, inner.style["borderRadius"])
            val gradient = inner.style["backgroundGradient"] as Map<*, *>
            assertEquals("linear", gradient["type"])
            assertEquals(listOf(1.0, 0.0), gradient["to"])
            val outer = all(root).first { it.children.contains(inner) }
            assertEquals("#ff0000", outer.style["backgroundColor"])
            assertEquals(48.0, outer.width)
            assertEquals(4.0, inner.x)
        }

    /** A picture with 25 characters of path data. */
    private fun triangle(): ImageVector =
        ImageVector
            .Builder(defaultWidth = 24.dp, defaultHeight = 24.dp, viewportWidth = 24f, viewportHeight = 24f)
            .path(fill = SolidColor(Color.Black)) {
                moveTo(2f, 2f)
                lineTo(22f, 2f)
                lineTo(12f, 20f)
                close()
            }.build()

    @Test
    fun aPictureDrawnFromPathsHasItsPaths() =
        reading { host ->
            val vector = triangle()
            setContent {
                RRMobileRoot { Icon(vector, contentDescription = null, tint = Color(0xFF336699), modifier = Modifier.testTag("icon")) }
            }
            val root = read(host)
            val icon = root.find("icon")
            assertEquals("image", icon.type)
            val drawing = icon.props["vector"] as Map<*, *>
            assertEquals(24.0, drawing["width"])
            assertEquals("#336699", drawing["tint"])
            val path = (drawing["children"] as List<*>).single() as Map<*, *>
            // Skia ends a closed shape with a line back to where it began.
            assertEquals("M 2 2L 22 2L 12 20L 2 2Z", path["d"])
            assertEquals("#000000", path["fill"])
        }

    @Test
    fun aDrawingWithMorePathDataThanTheLimitHasNoPaths() {
        val screen: @Composable () -> Unit = {
            RRMobileRoot {
                Column {
                    Icon(triangle(), contentDescription = null, modifier = Modifier.testTag("icon"))
                    Canvas(Modifier.testTag("canvas").size(40.dp)) { drawCircle(Color.Red) }
                    Box(Modifier.testTag("box").size(40.dp).background(Color.Blue))
                }
            }
        }
        reading(RecordOptions { maxDrawingLength = 0 }) { host ->
            setContent(screen)
            val root = read(host)
            assertEquals("image", root.find("icon").type)
            assertNull(root.find("icon").props["vector"])
            assertTrue(all(root).none { it.props["vector"] != null })
            // A simple background is a style of the view and no drawing.
            assertEquals("#0000ff", root.find("box").style["backgroundColor"])
        }
        reading { host ->
            setContent(screen)
            assertEquals(2, all(read(host)).count { it.props["vector"] != null })
        }
    }

    @Test
    fun controlsAreFoundByWhatTheySayForAccessibility() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Checkbox(checked = true, onCheckedChange = {}, modifier = Modifier.testTag("check"))
                        Switch(checked = false, onCheckedChange = {}, modifier = Modifier.testTag("switch"))
                    }
                }
            }
            val root = read(host)
            assertEquals("checkbox", root.find("check").type)
            assertEquals(true, root.find("check").props["checked"])
            assertEquals("switch", root.find("switch").type)
            assertEquals(false, root.find("switch").props["checked"])
        }

    @Test
    fun aScrollingColumnScrollsAndALazyListIsAClippedView() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        val state = rememberScrollState(initial = 30)
                        Column(Modifier.height(50.dp).testTag("scroll").verticalScroll(state)) {
                            repeat(10) { Text("Row $it", modifier = Modifier.height(20.dp).testTag("row$it")) }
                        }
                        LazyColumn(Modifier.height(50.dp).fillMaxWidth().testTag("lazy")) {
                            items(100) { Text("Item $it", modifier = Modifier.height(20.dp)) }
                        }
                    }
                }
            }
            val reading = read(host)
            val density = host.readings.last().density
            val scroll = reading.find("scroll")
            assertEquals(30 / density, scroll.props["scrollY"])
            assertEquals(200.0, scroll.props["contentHeight"])
            // Children are positioned in the content: scrolling does not move them.
            assertEquals(20.0, reading.find("row1").y)
            val lazy = reading.find("lazy")
            assertNull(lazy.props["scrollY"])
            assertEquals(true, lazy.style["clip"])
            assertTrue(all(lazy).count { it.type == "text" } in 3..6)
        }

    @Test
    fun theItemsOfALazyLayoutAreWhereTheScreenShowsThem() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column(Modifier.width(100.dp)) {
                        // Scrolled to an item and 5 pixels into it. Compose gives only a guess of how far that is.
                        LazyColumn(Modifier.height(50.dp).testTag("list"), state = rememberLazyListState(7, 5)) {
                            items(100) { Text("Item $it", modifier = Modifier.height(20.dp).testTag("item$it")) }
                        }
                        LazyRow(Modifier.testTag("row"), state = rememberLazyListState(3, 5)) {
                            items(100) { Text("Card $it", modifier = Modifier.width(60.dp).testTag("card$it")) }
                        }
                        HorizontalPager(rememberPagerState(initialPage = 2) { 5 }, Modifier.testTag("pager")) {
                            Text("Page $it", modifier = Modifier.fillMaxWidth().testTag("page$it"))
                        }
                    }
                }
            }
            val reading = read(host)
            val moved =
                5 /
                    host.readings
                        .last()
                        .density
                        .toDouble()
            assertEquals(-moved, reading.find("item7").y, 0.1)
            assertEquals(20 - moved, reading.find("item8").y, 0.1)
            assertEquals(-moved, reading.find("card3").x, 0.1)
            assertEquals(60 - moved, reading.find("card4").x, 0.1)
            assertEquals(0.0, reading.find("page2").x, 0.1)
        }

    @Test
    fun aPopupComesAfterTheScreenUnderIt() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Box {
                        Text("Under")
                        Popup { Text("Over", modifier = Modifier.testTag("over")) }
                    }
                }
            }
            val root = read(host)
            assertEquals(2, root.children.size)
            assertEquals(listOf("Under"), all(root.children[0]).mapNotNull { it.props["text"] })
            assertEquals(listOf("Over"), all(root.children[1]).mapNotNull { it.props["text"] })
        }
}

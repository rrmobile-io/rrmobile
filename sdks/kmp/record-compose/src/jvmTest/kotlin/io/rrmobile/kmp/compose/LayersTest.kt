package io.rrmobile.kmp.compose

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.GenericShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.carousel.HorizontalMultiBrowseCarousel
import androidx.compose.material3.carousel.rememberCarouselState
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.painter.ColorPainter
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.ComposeUiTest
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.unit.dp
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals

/** Graphics layers, and clips that leave only a part of a box (specs/platforms/android.md, "Boxes of one view"). */
@OptIn(ExperimentalTestApi::class, RRMobileInternalApi::class)
class LayersTest {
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

    /** The middle half of a box, with round corners, the way Material's carousels mask their items. */
    private val middle =
        GenericShape { size, _ ->
            addRoundRect(RoundRect(Rect(size.width / 4f, 0f, size.width * 3f / 4f, size.height), CornerRadius(size.height / 4f)))
        }

    @OptIn(ExperimentalMaterial3Api::class)
    @Test
    fun theCardsOfACarouselAreCutToWhatShows() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    HorizontalMultiBrowseCarousel(
                        rememberCarouselState { 5 },
                        preferredItemWidth = 280.dp,
                        itemSpacing = 8.dp,
                        modifier = Modifier.width(370.dp).height(100.dp),
                    ) { index ->
                        Box(
                            Modifier
                                .fillMaxHeight()
                                .maskClip(RoundedCornerShape(20.dp))
                                .background(Color.Red)
                                .testTag("card$index"),
                        ) { Box(Modifier.fillMaxSize().background(Color.Blue).testTag("inside$index")) }
                    }
                }
            }
            val root = read(host)
            val first = root.find("card0")
            val second = root.find("card1")
            assertEquals(0.0, first.x, 0.5)
            // The second card is squeezed to what is left of the carousel, and what it holds stays centered in it.
            assertEquals(first.width + 8, second.x, 0.5)
            assertEquals(370 - first.width - 8, second.width, 0.5)
            assertEquals(20.0, second.style["borderRadius"])
            val inside = root.find("inside1")
            assertEquals(first.width, inside.width, 0.5)
            assertEquals((second.width - inside.width) / 2, inside.x, 0.5)
        }

    @Test
    fun aClipThatLeavesAPartOfABoxMakesTheBoxThatPart() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Box(
                            Modifier
                                .size(40.dp, 20.dp)
                                .clip(middle)
                                .background(Color.Blue)
                                .testTag("middle"),
                        ) {
                            Box(Modifier.testTag("inside").size(40.dp, 20.dp).background(Color.Green))
                        }
                        Image(ColorPainter(Color.Red), null, Modifier.size(40.dp, 20.dp).clip(middle).testTag("picture"))
                        Box(
                            Modifier
                                .size(40.dp, 20.dp)
                                .background(Color.Red)
                                .clip(middle)
                                .testTag("around"),
                        )
                    }
                }
            }
            val root = read(host)
            val box = root.find("middle")
            assertEquals(listOf(10.0, 20.0, 20.0), listOf(box.x, box.width, box.height))
            assertEquals(mapOf<String, Any?>("clip" to true, "borderRadius" to 5.0, "backgroundColor" to "#0000ff"), box.style)
            assertEquals(listOf(-10.0, 40.0), root.find("inside").let { listOf(it.x, it.width) })

            // A picture keeps its size, in a view that is the part the clip leaves.
            val picture = root.find("picture")
            assertEquals("image", picture.type)
            assertEquals(listOf(-10.0, 40.0), listOf(picture.x, picture.width))
            val frame = all(root).single { picture in it.children }
            assertEquals(listOf(10.0, 20.0), listOf(frame.x, frame.width))

            // A background drawn around the clip is not cut off.
            val around = root.find("around")
            assertEquals(listOf(0.0, 40.0), listOf(around.x, around.width))
        }

    @Test
    fun aLayerMadeWithABlockIsReadAsOneMadeWithValues() =
        reading { host ->
            setContent {
                RRMobileRoot {
                    Column {
                        Box(
                            Modifier
                                .graphicsLayer {
                                    alpha = 0.5f
                                    translationX = 12.dp.toPx()
                                    rotationZ = 30f
                                }.size(20.dp)
                                .background(Color.Red)
                                .testTag("block"),
                        )
                        // A layout modifier that places what is inside it in a graphics layer of its own.
                        Box(
                            Modifier
                                .size(20.dp)
                                .layout { measurable, constraints ->
                                    val placeable = measurable.measure(constraints)
                                    layout(placeable.width, placeable.height) {
                                        placeable.placeWithLayer(0, 0) { translationX = 7.dp.toPx() }
                                    }
                                }.background(Color.Yellow)
                                .testTag("placed"),
                        )
                        Box(Modifier.graphicsLayer(translationX = 5f, clip = true).size(20.dp).testTag("values"))
                    }
                }
            }
            val root = read(host)
            val block = root.find("block")
            assertEquals(12.0, block.x, 0.1)
            assertEquals(0.5, block.style["opacity"])
            assertEquals(mapOf<String, Any?>("rotation" to 30.0), block.style["transform"])
            assertEquals(7.0, root.find("placed").x, 0.1)
            assertEquals(5 / host.readings.last().density, root.find("values").x, 0.1)
        }
}

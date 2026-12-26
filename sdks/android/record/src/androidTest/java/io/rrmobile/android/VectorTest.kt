package io.rrmobile.android

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.InlineTextContent
import androidx.compose.foundation.text.appendInlineContent
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.PathData
import androidx.compose.ui.graphics.vector.group
import androidx.compose.ui.graphics.vector.path
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.Placeholder
import androidx.compose.ui.text.PlaceholderVerticalAlign
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrBlock
import io.rrmobile.android.compose.rrMask
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Feature 001: vector drawings, and views placed among the letters of a text. */
@RunWith(AndroidJUnit4::class)
class VectorTest : RecorderTest() {
    private fun icon(autoMirror: Boolean = false) =
        ImageVector
            .Builder("triangle", 24.dp, 24.dp, 24f, 24f, autoMirror = autoMirror)
            .apply {
                path(fill = SolidColor(Color.Black)) {
                    moveTo(2f, 2f)
                    lineTo(22f, 2f)
                    lineTo(12f, 22f)
                    close()
                }
            }.build()

    private val colors =
        ImageVector
            .Builder("colors", 24.dp, 24.dp, 24f, 24f)
            .apply {
                path(fill = SolidColor(Color.Red), pathFillType = PathFillType.EvenOdd) {
                    moveTo(0f, 0f)
                    horizontalLineTo(24f)
                    verticalLineTo(12f)
                    close()
                }
                group(
                    rotate = 90f,
                    pivotX = 12f,
                    pivotY = 12f,
                    clipPathData =
                        PathData {
                            moveTo(0f, 0f)
                            horizontalLineTo(12f)
                            verticalLineTo(12f)
                            close()
                        },
                ) {
                    addPath(
                        PathData {
                            moveTo(4f, 4f)
                            arcTo(4f, 4f, 0f, isMoreThanHalf = true, isPositiveArc = false, x1 = 8.125f, y1 = 4f)
                        },
                        stroke = SolidColor(Color.Blue),
                        strokeAlpha = 0.5f,
                        strokeLineWidth = 2f,
                        strokeLineCap = StrokeCap.Round,
                        strokeLineJoin = StrokeJoin.Bevel,
                        trimPathEnd = 0.5f,
                    )
                }
            }.build()

    /** A drawing whose path data is longer than the default of `maxDrawingLength`. */
    private val large =
        ImageVector
            .Builder("large", 24.dp, 24.dp, 24f, 24f)
            .apply {
                path(fill = SolidColor(Color.Black)) {
                    moveTo(0f, 0f)
                    for (step in 0 until 1500) lineTo(step % 24 + 0.25f, step % 23 + 0.75f)
                    close()
                }
            }.build()

    @Suppress("UNCHECKED_CAST")
    private fun Map<*, *>.drawing(): Map<String, Any?>? = this["vector"] as? Map<String, Any?>

    @Suppress("UNCHECKED_CAST")
    private fun Map<String, Any?>.nodes(): List<Map<String, Any?>> = this["children"] as List<Map<String, Any?>>

    @Test
    fun theMostPathDataOfADrawingIsAnOption() {
        show {
            Icon(icon(), null, Modifier.testTag("small"))
            Image(large, null, Modifier.testTag("large"))
            Canvas(Modifier.testTag("canvas").size(10.dp)) { drawRect(Color.Red) }
        }
        record(RecordOptions { maxDrawingLength = 100_000 })
        val more = latestSnapshot()
        assertNotNull(more.tagged("small").drawing())
        assertTrue(
            (
                more
                    .tagged("large")
                    .drawing()!!
                    .nodes()
                    .single()["d"] as String
            ).length > 10_000,
        )
        assertNotNull(more.tagged("canvas").drawing())

        startOver()
        record(RecordOptions { maxDrawingLength = 0 })
        val none = latestSnapshot()
        for (tag in listOf("small", "large", "canvas")) assertNull(tag, none.tagged(tag).drawing())
        assertEquals("image", none.tagged("small")["type"])
    }

    @Test
    fun vectorDrawingsAreRecordedAsTheirPaths() {
        val all =
            snapshot("vectors") {
                Icon(icon(), null, Modifier.testTag("tinted"), tint = Color.Red)
                Icon(icon(), null, Modifier.testTag("untinted"), tint = Color.Unspecified)
                Image(colors, null, Modifier.testTag("colors"))
                Image(painterResource(R.drawable.test_tinted), null, Modifier.testTag("own-tint"))
                Icon(painterResource(R.drawable.test_tinted), null, Modifier.testTag("icon-tint"), tint = Color.Blue)
                Image(ImageBitmap(4, 4), null, Modifier.testTag("bitmap"))
                Image(large, null, Modifier.testTag("large"))
                Box(Modifier.testTag("blocked").rrBlock()) { Icon(icon(), null, Modifier.testTag("hidden")) }
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
                    Icon(icon(autoMirror = true), null, Modifier.testTag("mirrored"))
                    Icon(icon(), null, Modifier.testTag("not-mirrored"))
                }
            }

        val tinted = all.tagged("tinted")
        assertEquals("image", tinted["type"])
        assertEquals(
            mapOf(
                "width" to 24f,
                "height" to 24f,
                "tint" to "#ff0000",
                "children" to listOf(mapOf("type" to "path", "d" to "M2 2L22 2L12 22Z", "fill" to "#000000")),
            ),
            tinted.drawing(),
        )
        assertNull(all.tagged("untinted").drawing()!!["tint"])

        val colors = all.tagged("colors").drawing()!!
        assertNull(colors["tint"])
        val (filled, group) = colors.nodes()
        assertEquals(mapOf("type" to "path", "d" to "M0 0H24V12Z", "fill" to "#ff0000", "fillRule" to "evenodd"), filled)
        assertEquals("group", group["type"])
        val transform = (group["transform"] as List<*>).map { (it as Number).toDouble() }
        listOf(0.0, 1.0, -1.0, 0.0, 24.0, 0.0).zip(transform).forEach { (expected, actual) -> assertEquals(expected, actual, 0.001) }
        assertEquals("M0 0H12V12Z", group["clip"])
        assertEquals(
            mapOf(
                "type" to "path",
                "d" to "M4 4A4 4 0 1 0 8.13 4",
                "stroke" to "#0000ff80",
                "strokeWidth" to 2f,
                "lineCap" to "round",
                "lineJoin" to "bevel",
                "trim" to listOf(0f, 0.5f, 0f),
            ),
            group.nodes().single(),
        )

        // The drawing's own tint, and Icon's tint in its place.
        assertEquals("#00ff00", all.tagged("own-tint").drawing()!!["tint"])
        assertEquals("#0000ff", all.tagged("icon-tint").drawing()!!["tint"])
        assertEquals(
            "M4 4h16v16h-16Z",
            all
                .tagged("own-tint")
                .drawing()!!
                .nodes()
                .single()["d"],
        )

        assertNull(all.tagged("bitmap").drawing())
        assertNull(all.tagged("large").drawing())
        // A blocked view is a placeholder, without its identifier.
        assertTrue(all.any { it["type"] == "placeholder" && it["label"] == "blocked" })
        assertTrue(all.none { it["identifier"] == "hidden" })

        val mirror =
            all
                .tagged("mirrored")
                .drawing()!!
                .nodes()
                .single()
        assertEquals(listOf(-1f, 0f, 0f, 1f, 24f, 0f), mirror["transform"])
        assertEquals(
            "path",
            all
                .tagged("not-mirrored")
                .drawing()!!
                .nodes()
                .single()["type"],
        )
    }

    @Test
    fun anIconAmongTheLettersOfAText() {
        var fontScale = 1f
        val inline =
            mapOf(
                "icon" to
                    InlineTextContent(Placeholder(20.sp, 20.sp, PlaceholderVerticalAlign.Center)) {
                        Icon(icon(), null, Modifier.testTag("inline-icon"), tint = Color.Red)
                    },
            )
        val sentence =
            buildAnnotatedString {
                append("Adjust ")
                appendInlineContent("icon", "[icon]")
                append(" ")
                withStyle(SpanStyle(fontWeight = FontWeight.Bold)) { append("now") }
            }
        val all =
            snapshot("inline") {
                fontScale = LocalDensity.current.fontScale
                Text(sentence, Modifier.testTag("sentence"), inlineContent = inline)
                Text(sentence, Modifier.testTag("masked").rrMask(), inlineContent = inline)
            }

        val text = all.tagged("sentence")
        assertEquals("Adjust \uFFFC now", text["text"])
        val span = (text["spans"] as List<*>).single() as Map<*, *>
        assertEquals(9, span["start"])
        assertEquals(12, span["end"])
        val box = (text["inline"] as List<*>).single() as Map<*, *>
        assertEquals(7, box["offset"])
        // Compose rounds the place to whole pixels.
        assertEquals(20.0 * fontScale, (box["width"] as Number).toDouble(), 0.4)
        assertEquals(20.0 * fontScale, (box["height"] as Number).toDouble(), 0.4)
        assertEquals("center", box["verticalAlign"])
        val icon = (box["children"] as List<*>).single() as Map<*, *>
        assertEquals("image", icon["type"])
        assertEquals("inline-icon", icon["identifier"])
        assertEquals(0.0, (icon["x"] as Number).toDouble(), 0.5)
        assertEquals(0.0, (icon["y"] as Number).toDouble(), 0.5)
        assertEquals("#ff0000", icon.drawing()!!["tint"])
        // The icon is inside the text, not beside it.
        assertTrue(all.none { it["identifier"] == "inline-icon" })

        // Masking leaves the box's character in place, so the box stays.
        val masked = all.tagged("masked")
        assertEquals("****** \uFFFC ***", masked["text"])
        assertEquals(7, ((masked["inline"] as List<*>).single() as Map<*, *>)["offset"])
    }
}

package io.rrmobile.android.compose

import androidx.compose.ui.graphics.vector.PathNode
import io.rrmobile.android.compose.internal.drawing.VectorReader
import io.rrmobile.android.internal.InlineText
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** The pure parts of feature 001: path data, group transforms and the text around inline boxes. */
class VectorPathTest {
    @Test
    fun everyCommandIsWrittenAsSvgPathData() {
        val d =
            VectorReader.pathData(
                listOf(
                    PathNode.MoveTo(1f, 2f),
                    PathNode.RelativeMoveTo(-1f, 0.5f),
                    PathNode.LineTo(3f, 4f),
                    PathNode.RelativeLineTo(1f, 1f),
                    PathNode.HorizontalTo(5f),
                    PathNode.RelativeHorizontalTo(-2f),
                    PathNode.VerticalTo(6f),
                    PathNode.RelativeVerticalTo(0.25f),
                    PathNode.CurveTo(1f, 2f, 3f, 4f, 5f, 6f),
                    PathNode.RelativeCurveTo(1f, 1f, 2f, 2f, 3f, 3f),
                    PathNode.ReflectiveCurveTo(1f, 2f, 3f, 4f),
                    PathNode.RelativeReflectiveCurveTo(1f, 2f, 3f, 4f),
                    PathNode.QuadTo(1f, 2f, 3f, 4f),
                    PathNode.RelativeQuadTo(1f, 2f, 3f, 4f),
                    PathNode.ReflectiveQuadTo(1f, 2f),
                    PathNode.RelativeReflectiveQuadTo(1f, 2f),
                    PathNode.ArcTo(4f, 5f, 30f, true, false, 6f, 7f),
                    PathNode.RelativeArcTo(4f, 5f, 0f, false, true, -6f, 7f),
                    PathNode.Close,
                ),
            )
        assertEquals(
            "M1 2m-1 0.5L3 4l1 1H5h-2V6v0.25C1 2 3 4 5 6c1 1 2 2 3 3S1 2 3 4s1 2 3 4Q1 2 3 4q1 2 3 4T1 2t1 2A4 5 30 1 0 6 7a4 5 0 0 1 -6 7Z",
            d,
        )
    }

    @Test
    fun numbersAreRoundedToTwoDecimalPlaces() {
        assertEquals(
            "M12.35 -0.1L0 3.5L100 0.01",
            VectorReader
                .pathData(listOf(PathNode.MoveTo(12.3456f, -0.104f), PathNode.LineTo(-0.004f, 3.5f), PathNode.LineTo(99.999f, 0.006f))),
        )
    }

    @Test
    fun aGroupThatChangesNothingHasNoTransform() {
        assertNull(VectorReader.matrix(0f, 12f, 12f, 1f, 1f, 0f, 0f))
    }

    @Test
    fun aGroupTurnsAndScalesAroundItsPivotAndThenMoves() {
        // Turned a quarter around (12, 12): (0, 0) is drawn at (24, 0).
        assertEquals(listOf(0f, 1f, -1f, 0f, 24f, 0f), VectorReader.matrix(90f, 12f, 12f, 1f, 1f, 0f, 0f))
        // Doubled around (10, 10) and moved by (1, 2): (0, 0) is drawn at (-9, -8).
        assertEquals(listOf(2f, 0f, 0f, 2f, -9f, -8f), VectorReader.matrix(0f, 10f, 10f, 2f, 2f, 1f, 2f))
    }

    @Test
    fun theTextKeptForAnInlineViewBecomesOneCharacter() {
        val inline = InlineText(listOf(7 to 13, 14 to 15))
        assertEquals("Adjust ￼ ￼now", inline.text("Adjust [icon] Xnow"))
        assertEquals(7, inline.start(7))
        assertEquals(8, inline.start(13))
        assertEquals(7, inline.start(10))
        assertEquals(8, inline.end(10))
        assertEquals(10, inline.start(15))
        assertEquals(13, inline.end(18))
        assertEquals(3, inline.start(3))
    }
}

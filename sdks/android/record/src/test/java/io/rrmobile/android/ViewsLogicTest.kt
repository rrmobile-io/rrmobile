package io.rrmobile.android

import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.drawing.Tints
import io.rrmobile.android.internal.text.TextGaps
import io.rrmobile.android.internal.views.ViewMarks
import org.junit.Assert.assertEquals
import org.junit.Test

/** The parts of recording Android Views that need no device (feature spec 007). */
class ViewsLogicTest {
    @Test
    fun markersAreWordsOfATag() {
        assertEquals(ViewMarks.BLOCK, ViewMarks.wordsOf("rr-block"))
        assertEquals(ViewMarks.MASK or ViewMarks.IGNORE, ViewMarks.wordsOf("card rr-mask  rr-ignore"))
        assertEquals(ViewMarks.UNMASK, ViewMarks.wordsOf("first\trr-unmask\nlast"))
        // A word is the whole marker: nothing else that holds one counts.
        assertEquals(0, ViewMarks.wordsOf("rr-masked my-rr-block rr-"))
        assertEquals(0, ViewMarks.wordsOf("RR-BLOCK"))
    }

    @Test
    fun aTintTakesTheShapesTransparency() {
        // The default tint: the tint's color where the shape is.
        assertEquals(0xFF00FF00.toInt(), Tints.srcIn(0xFF00FF00.toInt(), 0xFF000000.toInt()))
        assertEquals(0x8000FF00.toInt(), Tints.srcIn(0xFF00FF00.toInt(), 0x80123456.toInt()))
        assertEquals(0x4000FF00, Tints.srcIn(0x8000FF00.toInt(), 0x80FFFFFF.toInt()))
        assertEquals(0x0000FF00, Tints.srcIn(0xFF00FF00.toInt(), 0x00FFFFFF))
    }

    @Test
    fun aTintOverTheShape() {
        // An opaque tint replaces the color and keeps how see-through the shape is.
        assertEquals(0x80FF0000.toInt(), Tints.srcAtop(0xFFFF0000.toInt(), 0x800000FF.toInt()))
        // A tint that is half see-through is mixed with the color.
        assertEquals(0xFF80007F.toInt(), Tints.srcAtop(0x80FF0000.toInt(), 0xFF0000FF.toInt()))
        assertEquals(0xFFFF0000.toInt(), Tints.srcOver(0xFFFF0000.toInt(), 0x800000FF.toInt()))
        assertEquals(0xFF0000FF.toInt(), Tints.srcOver(0x00FF0000, 0xFF0000FF.toInt()))
        assertEquals(0xFF800000.toInt(), Tints.modulate(0xFF808080.toInt(), 0xFFFF0000.toInt()))
    }

    @Test
    fun offsetsSkipTheLettersAnEllipsisStandsFor() {
        // "The court sn…" as Android lays it out: the ellipsis at 12, and 12 letters it stands for after it.
        val gaps = TextGaps(intArrayOf(13, 25), 1, 13)
        assertEquals(4, gaps.of(4))
        assertEquals(12, gaps.of(12))
        assertEquals(13, gaps.of(13))
        assertEquals(13, gaps.of(20))
        assertEquals(13, gaps.of(25))
        // Two lines that were each cut short.
        val two = TextGaps(intArrayOf(5, 8, 14, 20), 2, 30)
        assertEquals(5, two.of(5))
        assertEquals(5, two.of(8))
        assertEquals(7, two.of(10))
        assertEquals(11, two.of(16))
        assertEquals(13, two.of(22))
        // A text that was not cut keeps its offsets.
        assertEquals(9, TextGaps(null, 0, 20).of(9))
    }

    @Test
    fun colorsAndNumbers() {
        assertEquals("#3366cc", PathData.hex(0xFF3366CC.toInt()))
        assertEquals("#3366cc80", PathData.hex(0x803366CC.toInt()))
        assertEquals("#00000000", PathData.hex(0))
        val out = StringBuilder()
        PathData.number(out, 12.5f)
        out.append(' ')
        PathData.number(out, -0.004f)
        out.append(' ')
        PathData.number(out, 3f)
        assertEquals("12.5 0 3", out.toString())
    }
}

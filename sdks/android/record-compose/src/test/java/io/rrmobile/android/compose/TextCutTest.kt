package io.rrmobile.android.compose

import io.rrmobile.android.compose.internal.text.TextCut
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** Where the offsets of a whole text fall in the text the screen showed. */
class TextCutTest {
    private val whole = "The court sneaker returns"

    @Test
    fun aTextThatWasNotCutHasNoCut() {
        assertNull(TextCut.between(whole, whole))
    }

    @Test
    fun anEllipsisAtTheEnd() {
        val cut = TextCut.between(whole, "The court sn\u2026")!!
        assertEquals(listOf(12, 25, 1), listOf(cut.from, cut.to, cut.inPlace))
        // A span before the cut keeps its place. One that reaches into the cut ends before the ellipsis.
        assertEquals(4 to 9, cut.start(4) to cut.end(9))
        assertEquals(10 to 12, cut.start(10) to cut.end(20))
        // One that lies in what was cut is empty.
        assertEquals(13 to 12, cut.start(14) to cut.end(20))
    }

    @Test
    fun anEllipsisAtTheStart() {
        val cut = TextCut.between(whole, "\u2026er returns")!!
        assertEquals(listOf(0, 15, 1), listOf(cut.from, cut.to, cut.inPlace))
        // "returns" is at 18 to 25 of the whole text, and at 4 to 11 of what was shown.
        assertEquals(4 to 11, cut.start(18) to cut.end(25))
        // A span from the cut part into the shown part begins after the ellipsis.
        assertEquals(1 to 3, cut.start(4) to cut.end(17))
    }

    @Test
    fun anEllipsisInTheMiddle() {
        val cut = TextCut.between(whole, "The co\u2026turns")!!
        assertEquals(listOf(6, 20, 1), listOf(cut.from, cut.to, cut.inPlace))
        assertEquals(0 to 3, cut.start(0) to cut.end(3))
        assertEquals(7 to 12, cut.start(20) to cut.end(25))
        assertEquals(0 to 12, cut.start(0) to cut.end(25))
    }

    @Test
    fun aTextThatStopsWithNothingInPlace() {
        val cut = TextCut.between(whole, "The court ")!!
        assertEquals(listOf(10, 25, 0), listOf(cut.from, cut.to, cut.inPlace))
        assertEquals(4 to 10, cut.start(4) to cut.end(25))
    }

    @Test
    fun aRepeatedLetterBesideTheCutIsCountedOnce() {
        // The shown text is shorter than the letters the two ends have in common with the whole.
        val cut = TextCut.between("aaaa", "aa")!!
        assertEquals(listOf(2, 4, 0), listOf(cut.from, cut.to, cut.inPlace))
    }
}

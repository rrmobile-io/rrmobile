package io.rrmobile.android.internal.text

/**
 * Moves an offset into the text Android laid out to the text that is recorded, which lacks the
 * first [count] ranges of [removed], each a start and an end, and is [length] long. Android keeps
 * the letters an ellipsis stands for in the text it lays out; the recorded text does not have them.
 */
internal class TextGaps(
    private val removed: IntArray?,
    private val count: Int,
    private val length: Int,
) {
    fun of(offset: Int): Int {
        var moved = offset
        if (removed != null) {
            for (gap in 0 until count) {
                val from = removed[gap * 2]
                if (offset <= from) break
                moved -= minOf(offset, removed[gap * 2 + 1]) - from
            }
        }
        return moved.coerceIn(0, length)
    }
}

package io.rrmobile.kmp.compose.internal

import kotlin.time.TimeSource

/**
 * What the device left out of a text: the letters from [from] to [to] of the whole text, with
 * [inPlace] letters shown in their place, an ellipsis or nothing (specs/platforms/android.md,
 * "Boxes of one view", rule 7).
 */
internal class TextCut(
    val shown: String,
    val from: Int,
    val to: Int,
    val inPlace: Int,
) {
    /** Where a span that begins at [offset] of the whole text begins in the shown text. */
    fun start(offset: Int): Int =
        when {
            offset <= from -> offset
            offset >= to -> offset - (to - from) + inPlace
            else -> from + inPlace
        }

    /** Where a span that ends at [offset] of the whole text ends in the shown text. */
    fun end(offset: Int): Int =
        when {
            offset <= from -> offset
            offset >= to -> offset - (to - from) + inPlace
            else -> from
        }

    companion object {
        /** `null` when the shown text is the whole text. */
        fun between(
            whole: String,
            shown: String,
        ): TextCut? {
            if (shown == whole) return null
            val most = minOf(whole.length, shown.length)
            var head = 0
            while (head < most && whole[head] == shown[head]) head++
            var tail = 0
            while (tail < most - head && whole[whole.length - 1 - tail] == shown[shown.length - 1 - tail]) tail++
            return TextCut(shown, head, whole.length - tail, shown.length - head - tail)
        }
    }
}

/**
 * Puts one U+FFFC character in place of each of [ranges], the text Compose keeps for an inline
 * view and does not show, and moves offsets into the text to match (specs/format/wireframes.md,
 * "Inline content"). The ranges are in order and do not overlap.
 */
internal class InlineText(
    private val ranges: List<Pair<Int, Int>>,
) {
    fun text(text: String): String {
        val out = StringBuilder(text.length)
        var at = 0
        for ((start, end) in ranges) {
            out.append(text, at, start).append(OBJECT)
            at = end
        }
        return out.append(text, at, text.length).toString()
    }

    /** Where an offset that starts something lands. One inside a range lands on its character. */
    fun start(offset: Int): Int = move(offset, inside = 0)

    /** Where an offset that ends something lands. One inside a range lands just after its character. */
    fun end(offset: Int): Int = move(offset, inside = 1)

    private fun move(
        offset: Int,
        inside: Int,
    ): Int {
        var removed = 0
        for ((start, end) in ranges) {
            if (offset <= start) break
            if (offset < end) return start - removed + inside
            removed += end - start - 1
        }
        return offset - removed
    }

    companion object {
        const val OBJECT = '￼'
    }
}

/** A place a text leaves for an inline view: its character in the recorded text, and its box in the text's box, in points. */
internal class InlineSlot(
    val offset: Int,
    val x: Double,
    val y: Double,
    val width: Double,
    val height: Double,
    val verticalAlign: String?,
)

/** The time the reader goes by, in milliseconds from a start of its own. A test sets it. */
internal object ReaderClock {
    private val start = TimeSource.Monotonic.markNow()

    var now: () -> Long = { start.elapsedNow().inWholeMilliseconds }

    fun reset() {
        now = { start.elapsedNow().inWholeMilliseconds }
    }
}

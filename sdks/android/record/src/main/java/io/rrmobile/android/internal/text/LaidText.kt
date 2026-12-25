package io.rrmobile.android.internal.text

import android.text.Layout
import android.text.Spanned
import android.text.style.ReplacementSpan
import io.rrmobile.android.internal.InlineText

/**
 * What the first lines of a `Layout` show of its text: the letters, without those an ellipsis
 * stands for, and the spans that draw in place of letters.
 */
internal class LaidText(
    val end: Int,
    val shown: String,
    val cutShort: Boolean,
    val replaced: List<Replaced>?,
    val boxes: InlineText?,
    val offsets: TextOffsets,
) {
    companion object {
        /** Reads the first [lines] lines of [layout], whose text is [source]. */
        fun of(
            layout: Layout,
            source: CharSequence,
            lines: Int,
        ): LaidText {
            val end = layout.getLineEnd(lines - 1).coerceIn(0, source.length)

            // Where an ellipsis is, Android keeps the letters it stands for in the text, as zero-width
            // characters after the ellipsis. They are taken out, and every offset moves with them.
            var removed: IntArray? = null
            var gaps = 0
            for (line in 0 until lines) {
                val count = layout.getEllipsisCount(line)
                if (count <= 1) continue
                val from = layout.getLineStart(line) + layout.getEllipsisStart(line) + 1
                val to = minOf(from + count - 1, end)
                if (to <= from) continue
                val list = removed?.let { if (it.size >= (gaps + 1) * 2) it else it.copyOf(it.size * 2) } ?: IntArray(4)
                list[gaps * 2] = from
                list[gaps * 2 + 1] = to
                removed = list
                gaps++
            }
            val laidOut = source.subSequence(0, end).toString()
            val shown =
                if (removed == null) {
                    laidOut
                } else {
                    val out = StringBuilder(end)
                    var at = 0
                    for (gap in 0 until gaps) {
                        out.append(laidOut, at, removed[gap * 2])
                        at = removed[gap * 2 + 1]
                    }
                    out.append(laidOut, at, end).toString()
                }
            val gone = TextGaps(removed, gaps, shown.length)

            // A span that draws in place of letters is an inline box, and its letters are one
            // U+FFFC character (rule 18).
            val replaced = if (source is Spanned) replaced(source, end, gone) else null
            val boxes = if (replaced == null) null else InlineText(replaced.map { it.shownFrom to it.shownTo })
            val offsets = TextOffsets(gone, boxes)

            return LaidText(end, shown, removed != null, replaced, boxes, offsets)
        }

        /** The spans that draw in place of letters the screen shows, in the order of their letters. Null when there are none. */
        private fun replaced(
            text: Spanned,
            end: Int,
            gone: TextGaps,
        ): List<Replaced>? {
            val spans = text.getSpans(0, end, ReplacementSpan::class.java)
            if (spans.isEmpty()) return null
            val list = ArrayList<Replaced>(spans.size)
            for (span in spans) {
                val from = text.getSpanStart(span)
                val to = minOf(text.getSpanEnd(span), end)
                if (from < 0 || to <= from) continue
                // One whose letters an ellipsis stands for is not shown, and is left out with them.
                val shownFrom = gone.of(from)
                val shownTo = gone.of(to)
                if (shownTo > shownFrom) list.add(Replaced(span, from, to, shownFrom, shownTo))
            }
            list.sortBy { it.shownFrom }
            // Two that cover the same letters: the first one draws.
            var index = 1
            while (index < list.size) if (list[index].shownFrom < list[index - 1].shownTo) list.removeAt(index) else index++
            return list.takeIf { it.isNotEmpty() }
        }
    }
}

/** One span that draws in place of the letters from [from] to [to], which the recorded text has at [shownFrom] to [shownTo]. */
internal class Replaced(
    val span: ReplacementSpan,
    val from: Int,
    val to: Int,
    val shownFrom: Int,
    val shownTo: Int,
)

/** Offsets into the text Android laid out, moved to the text that is recorded. */
internal class TextOffsets(
    private val gone: TextGaps,
    private val boxes: InlineText?,
) {
    /** Where an offset that starts something lands. */
    fun start(offset: Int): Int = gone.of(offset).let { boxes?.start(it) ?: it }

    /** Where an offset that ends something lands. */
    fun end(offset: Int): Int = gone.of(offset).let { boxes?.end(it) ?: it }
}

/** Where each line after the first begins. An empty list says the text was on one line (specs/format/wireframes.md#line-breaks). */
internal fun lineBreaks(
    layout: Layout,
    lines: Int,
    offsets: TextOffsets,
): List<Int> =
    if (lines ==
        1
    ) {
        emptyList()
    } else {
        ArrayList<Int>(lines - 1).also { for (line in 1 until lines) it.add(offsets.start(layout.getLineStart(line))) }
    }

/** True when an ellipsis stands for letters in one of the first [lines] lines of [layout]. */
internal fun anyEllipsis(
    layout: Layout,
    lines: Int,
): Boolean {
    for (line in 0 until lines) if (layout.getEllipsisCount(line) > 0) return true
    return false
}

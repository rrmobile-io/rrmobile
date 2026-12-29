package io.rrmobile.android.internal.text

import android.text.Layout
import android.text.Spanned
import android.text.style.AlignmentSpan
import android.text.style.LeadingMarginSpan
import android.text.style.LineHeightSpan
import android.text.style.ParagraphStyle
import android.widget.TextView
import io.rrmobile.android.internal.InlineBox
import io.rrmobile.android.internal.PaintGradient
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.ViewPart
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.toPoints
import io.rrmobile.android.internal.views.ViewReading

/**
 * Records a `TextView` whose paragraphs have styles of their own (feature spec 007, rule 17):
 * an indent, a bullet, a quote stripe, an alignment or a line height. The format has a style for
 * a whole text only, so such a text is a `view` in the text's box that holds a text for each
 * paragraph, placed where the `Layout` put its lines, and the bullets and stripes Android draws
 * beside them. Everything comes from the `Layout` and the spans, which are public API.
 * Main thread only.
 */
internal class ViewParagraphs(
    private val density: Float,
) {
    /** A run of lines of one paragraph that start and end at the same places and sit on the same side. */
    private class Run(
        val first: Int,
        var last: Int,
        val left: Int,
        val right: Int,
        val side: String?,
    ) {
        fun isAt(
            left: Int,
            right: Int,
            side: String?,
        ): Boolean = this.left == left && this.right == right && this.side == side

        fun fills(width: Int): Boolean = left == 0 && right == width
    }

    private val runs = ArrayList<Run>()
    private val beside = ParagraphMarks()
    private val marks = beside.marks

    /**
     * True when the first [end] letters of [text] have a paragraph style that places, aligns or
     * spaces their lines. A text with none is recorded as one text, and this is all it costs.
     */
    fun styled(
        text: Spanned,
        end: Int,
    ): Boolean {
        val styles = text.getSpans(0, end, ParagraphStyle::class.java)
        for (style in styles) if (style is LeadingMarginSpan || style is AlignmentSpan || style is LineHeightSpan) return true
        return false
    }

    /**
     * True when two of the paragraphs in the first [lines] lines of [layout] sit on different
     * sides, as a paragraph in a script of the other direction does.
     */
    fun sides(
        view: TextView,
        layout: Layout,
        text: CharSequence,
        lines: Int,
    ): Boolean {
        if (lines < 2) return false
        var first: String? = null
        var seen = false
        for (line in 0 until lines) {
            val from = layout.getLineStart(line)
            if (from != 0 && text[from - 1] != '\n') continue
            val side = textSide(view, layout, line) ?: "left"
            if (!seen) {
                first = side
                seen = true
            } else if (side != first) {
                return true
            }
        }
        return false
    }

    /**
     * Turns [whole], the text [view] shows read as one text, into the paragraphs of that text.
     * The first [lines] lines of [layout] are shown, and [start] moves an offset into [text], the
     * text the layout laid out, to the text that is recorded. A text of one paragraph that fills
     * the box and has nothing drawn beside it stays one text, with its paragraph's style.
     * [gradient] is the one the view fills its letters with, if it was read: each paragraph
     * holds its own part of it.
     */
    fun split(
        view: TextView,
        layout: Layout,
        text: Spanned,
        lines: Int,
        start: (Int) -> Int,
        whole: Wireframe,
        reading: ViewReading,
        gradient: PaintGradient? = null,
    ) {
        val recorded = whole.text ?: return
        runs.clear()
        beside.clear()
        for (line in 0 until lines) {
            val from = layout.getLineStart(line)
            val opens = from == 0 || text[from - 1] == '\n'
            // Where the line's room begins and ends once its margins are taken off, as Android places it.
            val left = layout.getParagraphLeft(line)
            val right = layout.getParagraphRight(line)
            val side = textSide(view, layout, line)
            val run = runs.lastOrNull()
            if (run == null || opens || !run.isAt(left, right, side)) {
                runs.add(Run(line, line, left, right, side))
            } else {
                run.last = line
            }
            beside.margins(view, layout, text, line, opens, runs.size - 1)
        }
        if (runs.isEmpty()) return

        val style = whole.style
        val only = runs[0]
        if (runs.size == 1 && marks.isEmpty() && only.fills(layout.width)) {
            val own = style ?: LinkedHashMap<String, Any?>().also { whole.style = it }
            restyle(view, layout, text, only, own)
            if (own.isEmpty()) whole.style = null
            return
        }

        // The style of the whole text is the style of each paragraph. The box cuts them off.
        val clip = style?.remove("clip")
        val padLeft = view.totalPaddingLeft.toFloat()
        val padTop = view.totalPaddingTop.toFloat()
        val children = ArrayList<Wireframe>(runs.size + marks.size)
        var next = 0
        for ((index, run) in runs.withIndex()) {
            // Android draws the margins of a line before its letters.
            while (next < marks.size && marks[next].run == index) {
                val mark = marks[next]
                val part =
                    Wireframe(
                        reading.ids.mark(view, next),
                        Wireframe.TYPE_VIEW,
                        points(mark.left),
                        points(mark.top),
                        points(mark.right - mark.left),
                        points(mark.bottom - mark.top),
                    )
                part.box = ViewPart(view, padLeft + mark.left, padTop + mark.top, padLeft + mark.right, padTop + mark.bottom)
                part.ownerIdentifier = reading.identifier
                val look = linkedMapOf<String, Any?>("backgroundColor" to PathData.hex(mark.color))
                if (mark.radius > 0f) look["borderRadius"] = points(mark.radius)
                part.style = look
                children.add(part)
                next++
            }
            val from = start(layout.getLineStart(run.first))
            var to = if (run.last + 1 < lines) start(layout.getLineStart(run.last + 1)) else recorded.length
            // The line break that ends a paragraph is not shown: the next paragraph's box begins below.
            if (to > from && recorded[to - 1] == '\n') to--
            if (to <= from || to > recorded.length) continue
            val top = layout.getLineTop(run.first)
            val bottom = layout.getLineBottom(run.last)
            val part =
                Wireframe(
                    reading.ids.paragraph(view, index),
                    Wireframe.TYPE_TEXT,
                    points(run.left.toFloat()),
                    points(top.toFloat()),
                    points((run.right - run.left).toFloat()),
                    points((bottom - top).toFloat()),
                )
            part.box = ViewPart(view, padLeft + run.left, padTop + top, padLeft + run.right, padTop + bottom)
            part.ownerIdentifier = reading.identifier
            part.text = recorded.substring(from, to)
            // The privacy patterns are matched against the whole text, so a match masks every paragraph.
            part.wholeText = whole.wholeText ?: recorded
            part.lineBreaks =
                if (run.first ==
                    run.last
                ) {
                    emptyList()
                } else {
                    ArrayList<Int>(run.last - run.first).also {
                        for (line in run.first + 1..run.last) it.add(start(layout.getLineStart(line)) - from)
                    }
                }
            part.spans = whole.spans?.let { spans(it, from, to) }
            part.inline = whole.inline?.let { inline(it, from, to) }
            val own = if (style == null) LinkedHashMap() else LinkedHashMap(style)
            restyle(view, layout, text, run, own)
            // The gradient is spread over the box of the whole text.
            if (own.containsKey("colorGradient")) {
                gradient
                    ?.format(run.left.toFloat(), top.toFloat(), (run.right - run.left).toFloat(), (bottom - top).toFloat(), density)
                    ?.let { own["colorGradient"] = it }
            }
            if (own.isNotEmpty()) part.style = own
            children.add(part)
        }

        whole.type = Wireframe.TYPE_VIEW
        whole.text = null
        whole.wholeText = null
        whole.lineBreaks = null
        whole.spans = null
        whole.inline = null
        whole.style = if (clip == null) null else linkedMapOf("clip" to clip)
        whole.children = children
    }

    /**
     * Gives [style], a paragraph's copy of the text's style, the side of [run]'s lines and the
     * height of its lines as they were laid out: one line is as high as the screen shows it,
     * several are as far apart as the view lays them out, or as a line height span makes them.
     */
    private fun restyle(
        view: TextView,
        layout: Layout,
        text: Spanned,
        run: Run,
        style: MutableMap<String, Any?>,
    ) {
        style.remove("textAlign")
        style.remove("lineHeight")
        run.side?.let { style["textAlign"] = it }
        val height =
            when {
                run.first == run.last -> {
                    (layout.getLineBottom(run.first) - layout.getLineTop(run.first)).toFloat()
                }

                text.getSpans(layout.getLineStart(run.first), layout.getLineEnd(run.last), LineHeightSpan::class.java).isEmpty() -> {
                    view.lineHeight
                        .toFloat()
                }

                else -> {
                    (layout.getLineBaseline(run.last) - layout.getLineBaseline(run.first)).toFloat() / (run.last - run.first)
                }
            }
        if (height > 0f) style["lineHeight"] = points(height)
    }

    /** The spans of the whole text that reach into [from] to [to], cut there and counted from [from]. */
    private fun spans(
        spans: List<Map<String, Any?>>,
        from: Int,
        to: Int,
    ): List<Map<String, Any?>>? {
        var out: ArrayList<Map<String, Any?>>? = null
        for (span in spans) {
            val start = maxOf(span["start"] as Int, from)
            val end = minOf(span["end"] as Int, to)
            if (end <= start) continue
            val moved = LinkedHashMap(span)
            moved["start"] = start - from
            moved["end"] = end - from
            (out ?: ArrayList<Map<String, Any?>>().also { out = it }).add(moved)
        }
        return out
    }

    /** The inline boxes of the whole text that stand from [from] to [to], counted from [from]. */
    private fun inline(
        boxes: List<InlineBox>,
        from: Int,
        to: Int,
    ): List<InlineBox>? {
        var out: ArrayList<InlineBox>? = null
        for (box in boxes) {
            if (box.offset < from || box.offset >= to) continue
            (out ?: ArrayList<InlineBox>().also { out = it })
                .add(InlineBox(box.offset - from, box.width, box.height, box.verticalAlign, box.children))
        }
        return out
    }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)
}

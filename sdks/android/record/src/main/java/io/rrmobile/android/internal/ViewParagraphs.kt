package io.rrmobile.android.internal

import android.graphics.Canvas
import android.graphics.Paint
import android.os.Build
import android.text.Layout
import android.text.Spanned
import android.text.style.AlignmentSpan
import android.text.style.BulletSpan
import android.text.style.LeadingMarginSpan
import android.text.style.LineHeightSpan
import android.text.style.ParagraphStyle
import android.text.style.QuoteSpan
import android.widget.TextView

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
    )

    /** A bullet or a stripe, in the pixels of the layout, beside the lines of the run numbered [run]. */
    private class Mark(
        val left: Float,
        val top: Float,
        val right: Float,
        var bottom: Float,
        val color: Int,
        val radius: Float,
        val run: Int,
    )

    private val runs = ArrayList<Run>()
    private val marks = ArrayList<Mark>()

    /** The stripe each quote span drew last, so that the stripes of its lines become one. */
    private val stripes = HashMap<Any, Mark>()

    /** What Android's drawing of a margin span's class draws, worked out once per class. */
    private val kinds = HashMap<Class<*>, Int>()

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
        marks.clear()
        stripes.clear()
        for (line in 0 until lines) {
            val from = layout.getLineStart(line)
            val opens = from == 0 || text[from - 1] == '\n'
            // Where the line's room begins and ends once its margins are taken off, as Android places it.
            val left = layout.getParagraphLeft(line)
            val right = layout.getParagraphRight(line)
            val side = textSide(view, layout, line)
            val run = runs.lastOrNull()
            if (run == null || opens || run.left != left || run.right != right || run.side != side) {
                runs.add(Run(line, line, left, right, side))
            } else {
                run.last = line
            }
            margins(view, layout, text, line, opens, runs.size - 1)
        }
        if (runs.isEmpty()) return

        val style = whole.style
        val only = runs[0]
        if (runs.size == 1 && marks.isEmpty() && only.left == 0 && only.right == layout.width) {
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
     * Reads the margin spans of one line as Android draws them: from the side the paragraph
     * starts at, each span draws at the edge the ones before it left, then moves the edge on by
     * its margin. A bullet and a quote stripe are recorded as the shapes Android draws for them.
     * A margin span of any other class only moves the edge: its drawing is not recorded.
     */
    private fun margins(
        view: TextView,
        layout: Layout,
        text: Spanned,
        line: Int,
        opens: Boolean,
        run: Int,
    ) {
        val from = layout.getLineStart(line)
        val to = layout.getLineEnd(line)
        if (to <= from) return
        val until = text.nextSpanTransition(from, to, LeadingMarginSpan::class.java)
        val spans = text.getSpans(from, until, LeadingMarginSpan::class.java)
        if (spans.isEmpty()) return
        val dir = if (layout.getParagraphDirection(line) == Layout.DIR_RIGHT_TO_LEFT) -1 else 1
        var edge = if (dir < 0) layout.width else 0
        val top = layout.getLineTop(line).toFloat()
        val bottom = layout.getLineBottom(line).toFloat()
        for (span in spans) {
            try {
                // The first lines of a paragraph may have a margin of their own.
                var first = opens
                if (span is LeadingMarginSpan.LeadingMarginSpan2) {
                    val spanLine = layout.getLineForOffset(text.getSpanStart(span))
                    first = line < spanLine + span.leadingMarginLineCount
                }
                when (kind(span)) {
                    BULLET -> {
                        if (text.getSpanStart(span) ==
                            from
                        ) {
                            bullet(view, layout, span as BulletSpan, line, edge, dir, top, bottom, run)
                        }
                    }

                    QUOTE -> {
                        stripe(span as QuoteSpan, edge, dir, top, bottom, run)
                    }
                }
                edge += dir * span.getLeadingMargin(first)
            } catch (_: Throwable) {
                // An app's own span that fails draws nothing and takes no room.
            }
        }
    }

    /**
     * The dot a `BulletSpan` draws on the first line of its paragraph: a circle in the middle of
     * the line's height, its radius from the edge. From Android 9 the span says its radius and
     * color; before, it draws a dot of 3 pixels, a little larger with hardware drawing, in the
     * color of the text.
     */
    private fun bullet(
        view: TextView,
        layout: Layout,
        span: BulletSpan,
        line: Int,
        edge: Int,
        dir: Int,
        top: Float,
        bottom: Float,
        run: Int,
    ) {
        val radius: Float
        var color = 0
        var extra = 0
        if (Build.VERSION.SDK_INT >= 28) {
            radius = span.bulletRadius.toFloat()
            color = span.color
            // From Android 9 the dot stays in the middle of the letters, above the room the view adds below a line.
            extra = extra(view, layout, line)
        } else {
            radius = if (view.isHardwareAccelerated) OLD_BULLET_RADIUS * 1.2f else OLD_BULLET_RADIUS
        }
        if (radius <= 0f) return
        // A span made with no color draws in the color of the text.
        if (color == 0) color = view.currentTextColor
        val x = edge + dir * radius
        val y = (top + bottom - extra) / 2f
        marks.add(Mark(x - radius, y - radius, x + radius, y + radius, color, radius, run))
    }

    /**
     * The room a view adds below a line for its line spacing (`lineSpacingExtra` and
     * `lineSpacingMultiplier`), which Android does not hand out: worked back from the line's
     * height. The last line has none.
     */
    private fun extra(
        view: TextView,
        layout: Layout,
        line: Int,
    ): Int {
        if (line >= layout.lineCount - 1) return 0
        val multiplier = view.lineSpacingMultiplier
        val add = view.lineSpacingExtra
        if (multiplier == 1f && add == 0f) return 0
        if (multiplier <= 0f) return 0
        val height = layout.getLineBottom(line) - layout.getLineTop(line)
        return height - Math.round((height - add) / multiplier)
    }

    /**
     * The stripe a `QuoteSpan` draws along every line it covers, from the top of the line to its
     * bottom. The stripes of the lines one after another are one. Its width and color come from
     * the span; before Android 9 it is 2 pixels wide.
     */
    private fun stripe(
        span: QuoteSpan,
        edge: Int,
        dir: Int,
        top: Float,
        bottom: Float,
        run: Int,
    ) {
        val width = if (Build.VERSION.SDK_INT >= 28) span.stripeWidth else OLD_STRIPE_WIDTH
        if (width <= 0) return
        val left = minOf(edge, edge + dir * width).toFloat()
        val right = maxOf(edge, edge + dir * width).toFloat()
        val last = stripes[span]
        if (last != null && last.left == left && last.right == right && Math.abs(last.bottom - top) < 0.5f) {
            last.bottom = bottom
            return
        }
        val mark = Mark(left, top, right, bottom, span.color, 0f, run)
        marks.add(mark)
        stripes[span] = mark
    }

    /** Whether [span] draws what Android's bullet or quote stripe draws: its class is one of them, or one that does not draw in a way of its own. */
    private fun kind(span: LeadingMarginSpan): Int =
        kinds.getOrPut(span.javaClass) {
            when {
                span is BulletSpan && declarer(span.javaClass) === BulletSpan::class.java -> BULLET
                span is QuoteSpan && declarer(span.javaClass) === QuoteSpan::class.java -> QUOTE
                else -> OTHER
            }
        }

    private fun declarer(type: Class<*>): Class<*>? =
        try {
            type
                .getMethod(
                    "drawLeadingMargin",
                    Canvas::class.java,
                    Paint::class.java,
                    Int::class.java,
                    Int::class.java,
                    Int::class.java,
                    Int::class.java,
                    Int::class.java,
                    CharSequence::class.java,
                    Int::class.java,
                    Int::class.java,
                    Boolean::class.java,
                    Layout::class.java,
                ).declaringClass
        } catch (_: Throwable) {
            null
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
    private fun points(pixels: Float): Float = Math.round(pixels / density * 10f) / 10f

    private companion object {
        const val OTHER = 0
        const val BULLET = 1
        const val QUOTE = 2

        /** What `BulletSpan` and `QuoteSpan` draw before Android 9, which gives no getter for it. */
        const val OLD_BULLET_RADIUS = 3f
        const val OLD_STRIPE_WIDTH = 2
    }
}

package io.rrmobile.android.internal.text

import android.graphics.Canvas
import android.graphics.Paint
import android.os.Build
import android.text.Layout
import android.text.Spanned
import android.text.style.BulletSpan
import android.text.style.LeadingMarginSpan
import android.text.style.QuoteSpan
import android.widget.TextView

/** A bullet or a stripe, in the pixels of the layout, beside the lines of the run numbered [run]. */
internal class ParagraphMark(
    val left: Float,
    val top: Float,
    val right: Float,
    var bottom: Float,
    val color: Int,
    val radius: Float,
    val run: Int,
)

/** The bullets and quote stripes Android draws beside the lines of a text (feature spec 007, rule 17). Main thread only. */
internal class ParagraphMarks {
    /** The marks of the text being read, in the order Android draws them. */
    val marks = ArrayList<ParagraphMark>()

    /** The stripe each quote span drew last, so that the stripes of its lines become one. */
    private val stripes = HashMap<Any, ParagraphMark>()

    /** What Android's drawing of a margin span's class draws, worked out once per class. */
    private val kinds = HashMap<Class<*>, Int>()

    /** Forgets the marks of the last text. */
    fun clear() {
        marks.clear()
        stripes.clear()
    }

    /**
     * Reads the margin spans of one line as Android draws them: from the side the paragraph
     * starts at, each span draws at the edge the ones before it left, then moves the edge on by
     * its margin. A bullet and a quote stripe are recorded as the shapes Android draws for them.
     * A margin span of any other class only moves the edge: its drawing is not recorded.
     */
    fun margins(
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
        marks.add(ParagraphMark(x - radius, y - radius, x + radius, y + radius, color, radius, run))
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
        val goesOn = last != null && last.left == left && last.right == right && Math.abs(last.bottom - top) < 0.5f
        if (goesOn) {
            last.bottom = bottom
            return
        }
        val mark = ParagraphMark(left, top, right, bottom, span.color, 0f, run)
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

    private companion object {
        const val OTHER = 0
        const val BULLET = 1
        const val QUOTE = 2

        /** What `BulletSpan` and `QuoteSpan` draw before Android 9, which gives no getter for it. */
        const val OLD_BULLET_RADIUS = 3f
        const val OLD_STRIPE_WIDTH = 2
    }
}

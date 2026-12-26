package io.rrmobile.android.internal.text

import android.graphics.Paint
import android.graphics.Rect
import android.text.Layout
import android.text.Spanned
import android.view.View
import android.widget.TextView
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.toPoints
import io.rrmobile.android.internal.views.ViewReading

/** Reads a text that React Native's own text view draws (feature spec 010). Main thread only. */
internal class PreparedTextReader(
    private val density: Float,
    private val letters: LetterStyle,
    private val spans: TextSpanReader,
    private val inlines: InlineBoxReader,
    private val icons: IconOutlines,
) {
    private val letterBounds = Rect()

    /**
     * Fills [wireframe] with the text a React Native `PreparedLayoutTextView`, [view], draws: as a
     * `TextView` with the same layout is read, with the paint and the spans of [prepared]'s layout
     * (feature spec 010, rules 5 to 7). The view draws the layout at its padding, moved down by
     * the prepared layout's vertical offset, and the text's box is that of its lines. False when
     * it shows no letters.
     */
    fun prepared(
        view: View,
        prepared: PreparedText,
        wireframe: Wireframe,
        reading: ViewReading,
    ): Boolean {
        val layout = prepared.layout
        val source = layout.text ?: return false
        if (source.isEmpty()) return false
        var lines = layout.lineCount
        if (lines <= 0) return false
        val cut = prepared.maxLines in 1 until lines
        if (cut) lines = prepared.maxLines
        val laid = LaidText.of(layout, source, lines)
        val offsets = laid.offsets
        val shown = laid.boxes?.text(laid.shown) ?: laid.shown
        wireframe.text = shown
        // The whole text is the one getText() returns (rule 5), and the layout's where that cannot be read.
        if (cut || laid.cutShort || anyEllipsis(layout, lines)) wireframe.wholeText = (prepared.whole ?: source).toString()
        wireframe.lineBreaks = lineBreaks(layout, lines, offsets)

        // React Native gives the layout's paint the text's base attributes, and every letter its
        // color and the rest in spans.
        val paint = layout.paint
        val style = LinkedHashMap<String, Any?>()
        val color = paint.color
        val size = paint.textSize
        letters.font(paint, color, size, style)
        textSide(layout, 0, prepared.justified)?.let { style["textAlign"] = it }
        val lineHeight =
            if (lines == 1) {
                (layout.getLineBottom(0) - layout.getLineTop(0)).toFloat()
            } else {
                (layout.getLineBaseline(lines - 1) - layout.getLineBaseline(0)).toFloat() / (lines - 1)
            }
        if (lineHeight > 0f) style["lineHeight"] = points(lineHeight)
        letters.spacing(paint.letterSpacing, size).takeIf { it != 0f }?.let { style["letterSpacing"] = it }
        letters.decoration(paint)?.let { style["textDecoration"] = it }
        letters.variant(paint)?.let { style["fontVariant"] = it }

        // The box of the lines, at the padding and the offset (rule 7). Letters that reach past
        // the room inside the padding are cut off there only when the view's overflow says so.
        val left = view.paddingLeft
        val top = view.paddingTop + prepared.verticalOffset
        var width = layout.width
        var height = layout.getLineBottom(lines - 1)
        if (prepared.clips) {
            val roomWidth = view.width - left - view.paddingRight
            val roomHeight = (view.height - top - view.paddingBottom).toInt()
            if (width > roomWidth && roomWidth > 0) {
                width = roomWidth
                for (line in 0 until lines) {
                    if (layout.getLineLeft(line) < -ViewTextReader.EDGE ||
                        layout.getLineRight(line) > roomWidth + ViewTextReader.EDGE
                    ) {
                        style["clip"] = true
                    }
                }
            }
            if (height > roomHeight + 1 && roomHeight > 0) {
                height = roomHeight
                style["clip"] = true
            }
            // Letters taller than their line, such as a large text on a small line height, and
            // letters a tall inline view moves off their line, reach past the first line's top or
            // the last one's bottom, and are cut off at the view's.
            if (style["clip"] != true && lineHeight > 0f && (lineHeight < size || laid.boxes != null) &&
                tallerThanView(view, layout, lines, paint, top)
            ) {
                style["clip"] = true
            }
        }
        wireframe.x = points(left.toFloat())
        wireframe.y = points(top)
        wireframe.width = points(width.toFloat())
        wireframe.height = points(height.toFloat())

        if (source is Spanned) {
            val spans = this.spans.spans(paint, color, source, laid.end, offsets, react = true)
            // What every letter of the text shares is the text's style, not a span's.
            wireframe.spans = SharedSpanStyle.hoist(spans, shown.length, style)
            val replaced = laid.replaced
            val boxes = laid.boxes
            if (replaced != null && boxes != null) wireframe.inline = inlines.inline(view, paint, layout, source, replaced, boxes, reading)
        }
        if (style.isNotEmpty()) wireframe.style = style
        if (!cut && !laid.cutShort && laid.replaced == null) wireframe.glyphs = icons.glyphs(layout, source, lines, paint, color, wireframe)
        return true
    }

    /**
     * True when the letters of the first line reach above [view], or those of the last line below
     * it, by what the layout's paint says of them. [top] is where the layout starts in the view.
     */
    private fun tallerThanView(
        view: View,
        layout: Layout,
        lines: Int,
        paint: Paint,
        top: Float,
    ): Boolean {
        val text = layout.text?.toString() ?: return false
        return try {
            val first = layout.getLineEnd(0).coerceAtMost(text.length)
            paint.getTextBounds(text, 0, first, letterBounds)
            if (!letterBounds.isEmpty && top + layout.getLineBaseline(0) + letterBounds.top < -1f) return true
            val start = layout.getLineStart(lines - 1).coerceAtMost(text.length)
            val end = layout.getLineEnd(lines - 1).coerceAtMost(text.length)
            paint.getTextBounds(text, start, end, letterBounds)
            !letterBounds.isEmpty && top + layout.getLineBaseline(lines - 1) + letterBounds.bottom > view.height + 1f
        } catch (_: Throwable) {
            false
        }
    }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)
}

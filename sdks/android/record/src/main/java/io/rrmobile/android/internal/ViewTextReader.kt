package io.rrmobile.android.internal

import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.Spanned
import android.text.SpannedString
import android.text.TextPaint
import android.text.style.CharacterStyle
import android.text.style.ClickableSpan
import android.text.style.DynamicDrawableSpan
import android.text.style.ReplacementSpan
import android.view.View
import android.widget.TextView
import java.util.WeakHashMap

/**
 * Reads what a `TextView` shows (feature spec 007, rules 15 to 18 and 20): the text as the screen
 * shows it, the box its letters were laid out in, where its lines begin, its style, its spans and
 * the boxes of what is drawn in place of letters.
 * All of it comes from the view and its `Layout`, which are public API. Main thread only.
 */
internal class ViewTextReader(
    private val density: Float,
) {
    private val base = TextPaint()
    private val work = TextPaint()
    private val glyphPath = Path()
    private val icons = WeakHashMap<Layout, Icon>()
    private val paragraphs = ViewParagraphs(density)

    /**
     * Fills [wireframe] with the text [view] shows, and places it in the view: `x` and `y` are
     * measured from the view's top left corner, in points. False when the view shows no letters,
     * or was not laid out yet.
     */
    fun text(
        view: TextView,
        wireframe: Wireframe,
        reading: ViewReading,
    ): Boolean {
        val layout = view.layout ?: return false
        val source = layout.text
        if (source.isEmpty()) return false
        var lines = layout.lineCount
        if (lines <= 0) return false
        // A text that may have only so many lines stops at the end of the last one it shows.
        val most = view.maxLines
        val cut = most in 1 until lines
        if (cut) lines = most
        val laid = laid(layout, source, lines)
        val end = laid.end
        val replaced = laid.replaced
        val boxes = laid.boxes
        val offsets = laid.offsets

        wireframe.text = boxes?.text(laid.shown) ?: laid.shown
        // A text that was cut short is matched against the patterns in full (specs/api/privacy.md).
        if (cut || laid.cutShort || anyEllipsis(layout, lines)) wireframe.wholeText = view.text?.toString()
        wireframe.lineBreaks = lineBreaks(layout, lines, offsets)

        val style = LinkedHashMap<String, Any?>()
        style(view, view.currentTextColor, layout, lines, style)
        place(view, layout, layout.getLineBottom(lines - 1), lines, wireframe, style)
        val gradient = gradient(view, wireframe, style)
        if (source is Spanned) {
            val spans = spans(view.paint, view.currentTextColor, source, end, offsets)
            // React Native's text view of 0.88 is a TextView: it is recorded as the text view of
            // 0.89 is, what every letter shares in the text's style (feature spec 010, rules 4 and 5).
            wireframe.spans =
                if (reading.trait and ViewTraits.REACT != 0) SharedSpanStyle.hoist(spans, wireframe.text?.length ?: 0, style) else spans
            if (replaced != null && boxes != null) wireframe.inline = inline(view, view.paint, layout, source, replaced, boxes, reading)
        }
        if (style.isNotEmpty()) wireframe.style = style
        if (!cut && !laid.cutShort && replaced == null) {
            wireframe.glyphs = glyphs(layout, source, lines, view.paint, view.currentTextColor, wireframe)
            if (wireframe.glyphs != null) return true
        }
        // A text with paragraph styles is recorded paragraph by paragraph (rule 17), and so is a
        // text whose paragraphs sit on different sides, as each paragraph in the direction of its
        // own script does.
        val spanned = source as? Spanned
        if ((spanned != null && paragraphs.styled(spanned, end)) || paragraphs.sides(view, layout, source, lines)) {
            paragraphs.split(view, layout, spanned ?: SpannedString(source), lines, offsets::start, wireframe, reading, gradient)
        }
        return true
    }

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
        val laid = laid(layout, source, lines)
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
        if (color != Color.BLACK) style["color"] = PathData.hex(color)
        val size = paint.textSize
        points(size).takeIf { it != DEFAULT_FONT_SIZE }?.let { style["fontSize"] = it }
        weight(paint).takeIf { it != 400 }?.let { style["fontWeight"] = it }
        if (italic(paint)) style["fontStyle"] = "italic"
        SystemTypefaces.family(paint.typeface)?.takeIf { it != "sans-serif" }?.let { style["fontFamily"] = it }
        textSide(layout, 0, prepared.justified)?.let { style["textAlign"] = it }
        val lineHeight =
            if (lines == 1) {
                (layout.getLineBottom(0) - layout.getLineTop(0)).toFloat()
            } else {
                (layout.getLineBaseline(lines - 1) - layout.getLineBaseline(0)).toFloat() / (lines - 1)
            }
        if (lineHeight > 0f) style["lineHeight"] = points(lineHeight)
        round2(paint.letterSpacing * size / density).takeIf { it != 0f }?.let { style["letterSpacing"] = it }
        decoration(paint)?.let { style["textDecoration"] = it }
        variant(paint)?.let { style["fontVariant"] = it }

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
                    if (layout.getLineLeft(line) < -EDGE || layout.getLineRight(line) > roomWidth + EDGE) style["clip"] = true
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
            val spans = spans(paint, color, source, laid.end, offsets, react = true)
            // What every letter of the text shares is the text's style, not a span's.
            wireframe.spans = SharedSpanStyle.hoist(spans, shown.length, style)
            val replaced = laid.replaced
            val boxes = laid.boxes
            if (replaced != null && boxes != null) wireframe.inline = inline(view, paint, layout, source, replaced, boxes, reading)
        }
        if (style.isNotEmpty()) wireframe.style = style
        if (!cut && !laid.cutShort && laid.replaced == null) wireframe.glyphs = glyphs(layout, source, lines, paint, color, wireframe)
        return true
    }

    /**
     * The outlines of the letters of [wireframe], a text just read from the first [lines] lines of
     * [layout], when every one is a letter of an icon font: a character of Unicode's private use
     * areas, which only the app's own font can draw (feature spec 007, rule 44). Each run of
     * letters in one style is a path in its color, where the layout drew it. Null for any other
     * text, for letters the font has no outline for, and for outlines too long to record.
     */
    private fun glyphs(
        layout: Layout,
        source: CharSequence,
        lines: Int,
        paint: TextPaint,
        color: Int,
        wireframe: Wireframe,
    ): Glyphs? {
        val shown = wireframe.text ?: return null
        if (!IconLetters.only(shown) || !IconLetters.only(source)) return null
        // An icon that stays on the screen keeps its layout, and its outlines are made once.
        val clip = wireframe.style?.get("clip") == true
        val kept = icons[layout]
        if (kept != null && kept.matches(shown, color, wireframe.width, wireframe.height, clip)) return kept.glyphs
        val made = outlines(layout, source, lines, paint, color, wireframe)
        icons[layout] = Icon(shown, color, wireframe.width, wireframe.height, clip, made)
        return made
    }

    /** What [glyphs] made for a layout, and what it made it from. */
    private class Icon(
        val text: String,
        val color: Int,
        val width: Float,
        val height: Float,
        val clip: Boolean,
        val glyphs: Glyphs?,
    ) {
        fun matches(
            text: String,
            color: Int,
            width: Float,
            height: Float,
            clip: Boolean,
        ): Boolean = this.text == text && this.color == color && this.width == width && this.height == height && this.clip == clip
    }

    private fun outlines(
        layout: Layout,
        source: CharSequence,
        lines: Int,
        paint: TextPaint,
        color: Int,
        wireframe: Wireframe,
    ): Glyphs? {
        return try {
            val spanned = source as? Spanned
            val text = source.toString()
            val paths = ArrayList<Map<String, Any?>>(1)
            var reach: Reach? = null
            var length = 0
            for (line in 0 until lines) {
                val end = layout.getLineVisibleEnd(line)
                var from = layout.getLineStart(line)
                while (from < end) {
                    val to = spanned?.nextSpanTransition(from, end, CharacterStyle::class.java) ?: end
                    work.set(paint)
                    work.color = color
                    spanned?.getSpans(from, to, CharacterStyle::class.java)?.forEach { it.updateDrawState(work) }
                    glyphPath.rewind()
                    work
                        .getTextPath(
                            text,
                            from,
                            to,
                            layout.getPrimaryHorizontal(from),
                            (layout.getLineBaseline(line) + work.baselineShift).toFloat(),
                            glyphPath,
                        )
                    val writer = PathWriter(1f / density)
                    if (!PlatformPaths.write(glyphPath, writer)) return null
                    val d = writer.toString()
                    val drawn = writer.reach()
                    if (d.isNotEmpty() && drawn != null) {
                        length += d.length
                        if (length > MOST_PATH_DATA) return null
                        paths.add(linkedMapOf("type" to "path", "d" to d, "fill" to PathData.hex(work.color)))
                        reach = reach?.union(drawn) ?: drawn
                    }
                    from = to
                }
            }
            val drawn = reach ?: return null
            // The drawing's box is the text's, grown where a letter reaches outside it: the replay
            // draws a drawing inside its box only. A text that is cut off at its box stays in it.
            val own = Reach(0f, 0f, wireframe.width, wireframe.height)
            val box = if (wireframe.style?.get("clip") == true) own else drawn.union(own)
            val moved = box.left < 0f || box.top < 0f
            val children: List<Map<String, Any?>> =
                if (!moved) {
                    paths
                } else {
                    listOf(
                        linkedMapOf(
                            "type" to "group",
                            "transform" to listOf(1, 0, 0, 1, PathData.round2(-box.left), PathData.round2(-box.top)),
                            "children" to paths,
                        ),
                    )
                }
            val vector =
                linkedMapOf<String, Any?>(
                    "width" to PathData.round2(box.right - box.left),
                    "height" to PathData.round2(box.bottom - box.top),
                    "children" to children,
                )
            Glyphs(
                PathData.round2(box.left),
                PathData.round2(box.top),
                PathData.round2(box.right - box.left),
                PathData.round2(box.bottom - box.top),
                vector,
            )
        } catch (_: Throwable) {
            null
        }
    }

    /**
     * What the first [lines] lines of [layout] show of [source]: the letters, without those an
     * ellipsis stands for, and the spans that draw in place of letters.
     */
    private class Laid(
        val end: Int,
        val shown: String,
        val cutShort: Boolean,
        val replaced: List<Replaced>?,
        val boxes: InlineText?,
        val offsets: Offsets,
    )

    private fun laid(
        layout: Layout,
        source: CharSequence,
        lines: Int,
    ): Laid {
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
        val offsets = Offsets(gone, boxes)

        return Laid(end, shown, removed != null, replaced, boxes, offsets)
    }

    /** Where each line after the first begins. An empty list says the text was on one line (specs/format/wireframes.md#line-breaks). */
    private fun lineBreaks(
        layout: Layout,
        lines: Int,
        offsets: Offsets,
    ): List<Int> =
        if (lines ==
            1
        ) {
            emptyList()
        } else {
            ArrayList<Int>(lines - 1).also { for (line in 1 until lines) it.add(offsets.start(layout.getLineStart(line))) }
        }

    /**
     * Gives [style] the gradient the view fills its letters with, a shader on its paint, where
     * Android lets the shader be read (rules 16 and 43): a linear or radial one as
     * `colorGradient`, in place of the color, and any other kind as its first color. [wireframe]
     * has the text's box already. The view draws its layout at the top left corner of that box,
     * and the shader is in the layout's space. Returns the gradient, faded as the view draws it,
     * or null.
     */
    private fun gradient(
        view: TextView,
        wireframe: Wireframe,
        style: MutableMap<String, Any?>,
    ): PaintGradient? {
        val shader = view.paint.shader ?: return null
        // The text color's own transparency fades the gradient; its color is not drawn.
        val gradient = PaintGradients.of(shader)?.faded(Color.alpha(view.currentTextColor) / 255f) ?: return null
        val format = gradient.format(0f, 0f, wireframe.width * density, wireframe.height * density, density)
        if (format != null) {
            style.remove("color")
            style["colorGradient"] = format
        } else {
            style["color"] = PathData.hex(gradient.first)
        }
        return gradient
    }

    /** One span that draws in place of the letters from [from] to [to], which the recorded text has at [shownFrom] to [shownTo]. */
    private class Replaced(
        val span: ReplacementSpan,
        val from: Int,
        val to: Int,
        val shownFrom: Int,
        val shownTo: Int,
    )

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

    /**
     * The inline boxes of a text (rule 18): each as large as its span says, and a span that
     * shows a drawable, such as an `ImageSpan`, holds an image of the drawable.
     */
    private fun inline(
        view: View,
        paint: TextPaint,
        layout: Layout,
        text: Spanned,
        replaced: List<Replaced>,
        boxes: InlineText,
        reading: ViewReading,
    ): List<InlineBox> {
        val list = ArrayList<InlineBox>(replaced.size)
        // The wireframes in the boxes are parts of the view, counted through the text.
        var slot = ViewSlots.INLINE
        for (item in replaced) {
            val span = item.span
            work.set(paint)
            metrics.ascent = 0
            metrics.descent = 0
            val width =
                try {
                    span.getSize(work, text, item.from, item.to, metrics)
                } catch (_: Throwable) {
                    // An app's own span that fails takes no room.
                    0
                }
            // A span says how high it is by the room it asks for above and below the baseline.
            var height = metrics.descent - metrics.ascent
            var align: String? = null
            var children: List<Wireframe> = emptyList()
            if (span is DynamicDrawableSpan) {
                val look = lookOf(span, reading)
                if (look != null) {
                    height = look.height
                    // A text with more of them than a view has slots for keeps the boxes, empty.
                    if (slot + look.pieces.size <= ViewSlots.INLINE + ViewSlots.MOST_INLINE) {
                        children = look.wireframes(view, slot, reading)
                        slot += look.pieces.size
                    }
                }
                // The baseline is the format's default.
                align =
                    when (span.verticalAlignment) {
                        DynamicDrawableSpan.ALIGN_BOTTOM -> "bottom"
                        DynamicDrawableSpan.ALIGN_CENTER -> "center"
                        else -> null
                    }
            }
            var baseline = -metrics.ascent
            if (height <= 0) {
                val line = layout.getLineForOffset(item.from)
                height = layout.getLineBottom(line) - layout.getLineTop(line)
                baseline = layout.getLineBaseline(line) - layout.getLineTop(line)
            }
            // Any other span draws in code, which is run as a view's drawing code is (rule 18).
            if (span !is DynamicDrawableSpan && width > 0 && height > 0 && slot < ViewSlots.INLINE + ViewSlots.MOST_INLINE) {
                drawn(view, paint, span, text, item.from, item.to, width, height, baseline, slot, reading)?.let {
                    children = listOf(it)
                    slot++
                }
            }
            list.add(InlineBox(boxes.start(item.shownFrom), points(width.toFloat()), points(height.toFloat()), align, children))
        }
        return list
    }

    /** The canvas a span's drawing code is run into, made the first time one is. */
    private var spanCanvas: RecordingCanvas? = null

    /**
     * What [span] draws in its box, [width] by [height] pixels with the baseline [baseline]
     * pixels below its top, as a drawing in the box, or null when it draws no shape. Letters it
     * draws are left out, as in any drawing made in code. The span draws with a copy of the
     * view's paint.
     */
    private fun drawn(
        view: View,
        paint: TextPaint,
        span: ReplacementSpan,
        text: Spanned,
        from: Int,
        to: Int,
        width: Int,
        height: Int,
        baseline: Int,
        slot: Int,
        reading: ViewReading,
    ): Wireframe? {
        val canvas = spanCanvas ?: RecordingCanvas(PlatformPaths).also { spanCanvas = it }
        canvas.reset(density, width, height, tints = true, ofView = true)
        work.set(paint)
        try {
            span.draw(canvas, text, from, to, 0f, 0, baseline, height, work)
        } catch (_: Throwable) {
            // An app's own span that fails draws nothing.
            return null
        }
        val vector = canvas.result().behind ?: return null
        val part = Wireframe(reading.ids.part(view, slot), Wireframe.TYPE_IMAGE, 0f, 0f, points(width.toFloat()), points(height.toFloat()))
        part.put("vector", vector)
        part.drawn = true
        part.ownerIdentifier = reading.identifier
        return part
    }

    /** What the drawable of a span shows, read once for each span: some spans load their picture every time they are asked for it. */
    private class SpanLook(
        val height: Int,
        val pieces: List<Piece>,
        val inline: Boolean,
    ) {
        /** The wireframes of the drawable, placed in the span's box. Their IDs are the slots of [view] from [slot] on. */
        fun wireframes(
            view: View,
            slot: Int,
            reading: ViewReading,
        ): List<Wireframe> {
            if (pieces.isEmpty()) return emptyList()
            val list = ArrayList<Wireframe>(pieces.size)
            for ((index, piece) in pieces.withIndex()) {
                val style = piece.style
                val part =
                    Wireframe(
                        reading.ids.part(view, slot + index),
                        if (style != null) Wireframe.TYPE_VIEW else Wireframe.TYPE_IMAGE,
                        reading.points(piece.left),
                        reading.points(piece.top),
                        reading.points(piece.width),
                        reading.points(piece.height),
                    )
                if (style != null) {
                    part.style = LinkedHashMap(style)
                } else if (piece.vector != null) {
                    part.put("vector", piece.vector)
                    part.drawn = true
                } else if (piece.src != null && reading.inline) {
                    // A small vector drawable in one color (feature spec 005, rule 16), and never in a masked view.
                    part.put("src", piece.src)
                    part.put("fit", "fill")
                }
                part.ownerIdentifier = reading.identifier
                list.add(part)
            }
            return list
        }
    }

    private val looks = WeakHashMap<Any, SpanLook>()
    private val metrics = Paint.FontMetricsInt()

    private fun lookOf(
        span: DynamicDrawableSpan,
        reading: ViewReading,
    ): SpanLook? {
        val inline = reading.inline
        // A look read in a masked view has no PNG: it is read again once the view is not masked.
        looks[span]?.let { if (it.inline || !inline) return it }
        val drawable =
            try {
                span.drawable
            } catch (_: Throwable) {
                null
            } ?: return null
        val pieces = ArrayList<Piece>(1)
        reading.drawables.read(drawable, pieces, true, inline)
        // The span draws the drawable at its bounds in a box that starts at the bounds' origin, and is as high as their bottom.
        val look = SpanLook(drawable.bounds.bottom, if (pieces.size > MOST_PIECES) pieces.subList(0, MOST_PIECES) else pieces, inline)
        looks[span] = look
        return look
    }

    /** Offsets into the text Android laid out, moved to the text that is recorded. */
    private class Offsets(
        private val gone: TextGaps,
        private val boxes: InlineText?,
    ) {
        /** Where an offset that starts something lands. */
        fun start(offset: Int): Int = gone.of(offset).let { boxes?.start(it) ?: it }

        /** Where an offset that ends something lands. */
        fun end(offset: Int): Int = gone.of(offset).let { boxes?.end(it) ?: it }
    }

    /**
     * Fills [wireframe] with the hint [view] shows while its text is empty (rule 20). Android lays
     * the hint out in a layout of its own that it does not hand out, so the hint is placed where
     * the text would be, and its lines are known only when the view has one line.
     */
    fun hint(
        view: TextView,
        wireframe: Wireframe,
    ): Boolean {
        val hint = view.hint
        if (hint.isNullOrEmpty() || !view.text.isNullOrEmpty()) return false
        val layout = view.layout ?: return false
        wireframe.text = hint.toString()
        if (singleLine(view)) wireframe.lineBreaks = emptyList()
        val style = LinkedHashMap<String, Any?>()
        style(view, view.currentHintTextColor, layout, 1, style)
        // The empty text's layout takes the view's direction, while Android lays the hint out in
        // the direction of its own letters: a Latin hint starts at the left in right to left.
        hintSide(view, layout, hint)?.let { side -> if (side.isEmpty()) style.remove("textAlign") else style["textAlign"] = side }
        // The text area, which is at least the one line the empty text takes.
        val area = view.height - view.totalPaddingTop - view.totalPaddingBottom
        place(view, layout, maxOf(layout.height, area), 1, wireframe, style)
        style.remove("clip")
        if (style.isNotEmpty()) wireframe.style = style
        return true
    }

    /** One line of a text drawn in code: the runs of letters that stand on one baseline. */
    private class DrawnLine(
        val first: DrawnText,
        var right: Float,
    ) {
        val text = StringBuilder(first.text)
    }

    /**
     * Fills [wireframe] with a text that drawing code drew, from the [runs] of letters the
     * recorder's canvas kept (feature spec 007, rule 30), and places it where it was drawn, in
     * points. [whole] is the text before the code cut it short. False when there is none.
     *
     * Runs on one baseline are one line, from left to right. Material draws a title that is
     * changing its size twice, one fading into the other: of two runs in one place, the one
     * that is easier to see stays.
     */
    fun drawn(
        runs: List<DrawnText>,
        whole: CharSequence?,
        wireframe: Wireframe,
    ): Boolean {
        val lines = ArrayList<DrawnLine>(2)
        for (run in runs) {
            val right = run.left + run.paint.measureText(run.text) * run.scale
            val index = lines.indexOfFirst { Math.abs(it.first.baseline - run.baseline) < 0.5f }
            if (index < 0) {
                lines.add(DrawnLine(run, right))
                continue
            }
            val line = lines[index]
            if (run.left >= line.right - 0.5f) {
                line.text.append(run.text)
                line.right = right
            } else {
                val shows = Color.alpha(run.color) - Color.alpha(line.first.color)
                if (shows > 0 || (shows == 0 && run.text.length > line.text.length)) lines[index] = DrawnLine(run, right)
            }
        }
        if (lines.isEmpty()) return false
        lines.sortBy { it.first.baseline }

        // Android does not draw the space a line ends with. It is put back between two lines, so
        // that the words stay apart.
        val text = StringBuilder()
        val breaks = ArrayList<Int>(lines.size - 1)
        for ((index, line) in lines.withIndex()) {
            if (index > 0) {
                if (text.isNotEmpty() && !text.last().isWhitespace()) text.append(' ')
                breaks.add(text.length)
            }
            text.append(line.text)
        }
        val first = lines[0].first
        val paint = first.paint
        val scale = first.scale
        val metrics = paint.fontMetrics
        val left = lines.minOf { it.first.left }
        val right = lines.maxOf { it.right }
        val top = first.baseline + metrics.ascent * scale
        val bottom = lines.last().first.baseline + metrics.descent * scale

        wireframe.text = text.toString()
        if (whole != null && whole.toString() != wireframe.text) wireframe.wholeText = whole.toString()
        wireframe.lineBreaks = breaks
        wireframe.x = points(left)
        wireframe.y = points(top)
        wireframe.width = points(right - left)
        wireframe.height = points(bottom - top)

        val style = LinkedHashMap<String, Any?>()
        if (first.color != Color.BLACK) style["color"] = PathData.hex(first.color)
        val size = paint.textSize * scale
        points(size).takeIf { it != DEFAULT_FONT_SIZE }?.let { style["fontSize"] = it }
        weight(paint).takeIf { it != 400 }?.let { style["fontWeight"] = it }
        if (italic(paint)) style["fontStyle"] = "italic"
        SystemTypefaces.family(paint.typeface)?.takeIf { it != "sans-serif" }?.let { style["fontFamily"] = it }
        if (lines.size > 1) {
            // Lines that do not all start at the same place sit in the middle, or on the right.
            if (lines.any {
                    Math.abs(it.first.left - left) > 0.5f
                }
            ) {
                style["textAlign"] = if (lines.all { Math.abs(it.right - right) <= 0.5f }) "right" else "center"
            }
            style["lineHeight"] = points((lines.last().first.baseline - first.baseline) / (lines.size - 1))
        } else {
            style["lineHeight"] = points((metrics.descent - metrics.ascent) * scale)
        }
        round2(paint.letterSpacing * size / density).takeIf { it != 0f }?.let { style["letterSpacing"] = it }
        decoration(paint)?.let { style["textDecoration"] = it }
        wireframe.style = style
        return true
    }

    /** True for a view that shows its text on one line. */
    fun singleLine(view: TextView): Boolean = if (Build.VERSION.SDK_INT >= 29) view.isSingleLine else view.maxLines == 1

    /**
     * Places [wireframe] in the box the letters were laid out in, inside the view's padding
     * (rule 15). A text whose letters reach outside the room the view has for them is cut off
     * there; one whose letters fit is not, however wide the box it was laid out in.
     */
    private fun place(
        view: TextView,
        layout: Layout,
        textHeight: Int,
        lines: Int,
        wireframe: Wireframe,
        style: MutableMap<String, Any?>,
    ) {
        val left = view.totalPaddingLeft
        val top = view.totalPaddingTop
        var width = layout.width
        var height = textHeight
        val roomWidth = view.width - left - view.totalPaddingRight
        val roomHeight = view.height - top - view.extendedPaddingBottom
        // A text that scrolls sideways, such as any text on one line, is laid out in a box as
        // wide as Android can make one, and its letters may still fit.
        if (width > roomWidth && roomWidth > 0) {
            width = roomWidth
            if (sticksOut(view, layout, lines, roomWidth)) style["clip"] = true
        }
        if (height > roomHeight + 1 && roomHeight > 0) {
            height = roomHeight
            style["clip"] = true
        }
        wireframe.x = points(left.toFloat())
        wireframe.y = points(top.toFloat())
        wireframe.width = points(width.toFloat())
        wireframe.height = points(height.toFloat())
    }

    /**
     * True when the letters of one of the first [lines] lines of [layout] reach outside the
     * [room] the view has for them across. The view draws its layout moved back by its scroll
     * position and cuts it off at its padding.
     */
    private fun sticksOut(
        view: TextView,
        layout: Layout,
        lines: Int,
        room: Int,
    ): Boolean {
        val scroll = view.scrollX
        for (line in 0 until lines) {
            if (layout.getLineLeft(line) - scroll < -EDGE || layout.getLineRight(line) - scroll > room + EDGE) return true
        }
        return false
    }

    private fun anyEllipsis(
        layout: Layout,
        lines: Int,
    ): Boolean {
        for (line in 0 until lines) if (layout.getEllipsisCount(line) > 0) return true
        return false
    }

    /**
     * Writes the style [view] draws its text with (rule 16) into [style], in [color]. [layout]
     * and [lines] give the alignment and the height of a line; an input passes no layout.
     */
    fun style(
        view: TextView,
        color: Int,
        layout: Layout?,
        lines: Int,
        style: MutableMap<String, Any?>,
    ) {
        val paint = view.paint
        if (color != Color.BLACK) style["color"] = PathData.hex(color)
        val size = view.textSize
        points(size).takeIf { it != DEFAULT_FONT_SIZE }?.let { style["fontSize"] = it }
        weight(paint).takeIf { it != 400 }?.let { style["fontWeight"] = it }
        if (italic(paint)) style["fontStyle"] = "italic"
        // The format's default family is sans-serif, so only the other three are written.
        SystemTypefaces.family(paint.typeface)?.takeIf { it != "sans-serif" }?.let { style["fontFamily"] = it }
        if (layout != null) {
            textSide(view, layout, 0)?.let { style["textAlign"] = it }
            // One line is as high as the screen shows it. Several are as far apart as the view lays them out.
            val lineHeight =
                if (lines == 1 &&
                    layout.lineCount > 0
                ) {
                    (layout.getLineBottom(0) - layout.getLineTop(0)).toFloat()
                } else {
                    view.lineHeight.toFloat()
                }
            if (lineHeight > 0f) style["lineHeight"] = points(lineHeight)
        }
        // Letter spacing is in ems of the text size.
        round2(view.letterSpacing * size / density).takeIf { it != 0f }?.let { style["letterSpacing"] = it }
        decoration(paint)?.let { style["textDecoration"] = it }
        val radius = view.shadowRadius
        val shadowColor = view.shadowColor
        if (radius > 0f && Color.alpha(shadowColor) != 0) style["textShadow"] = shadow(radius, view.shadowDx, view.shadowDy, shadowColor)
        variant(paint)?.let { style["fontVariant"] = it }
    }

    /** A shadow behind the letters, as the format has it. */
    private fun shadow(
        radius: Float,
        dx: Float,
        dy: Float,
        color: Int,
    ): Map<String, Any?> {
        val shadow = linkedMapOf<String, Any?>("color" to PathData.hex(color))
        points(dx).takeIf { it != 0f }?.let { shadow["offsetX"] = it }
        points(dy).takeIf { it != 0f }?.let { shadow["offsetY"] = it }
        // Android blurs a radius r with a standard deviation of 0.57735 r + 0.5 pixels. The
        // format's blur is twice the standard deviation, as CSS has it.
        shadow["blur"] = points(2f * (BLUR_DEVIATION * radius + 0.5f))
        return shadow
    }

    /**
     * The small capitals a paint draws small letters as, and with `c2sc` capital letters too: a
     * feature of the font, which the paint's font feature settings turn on.
     */
    private fun variant(paint: Paint): String? {
        val features = paint.fontFeatureSettings ?: return null
        if (!on(features, "smcp")) return null
        return if (on(features, "c2sc")) "all-small-caps" else "small-caps"
    }

    /** True when [features] names [tag] and does not turn it off, as `'smcp' 0` and `'smcp' off` do. */
    private fun on(
        features: String,
        tag: String,
    ): Boolean {
        val at = features.indexOf(tag)
        if (at < 0) return false
        val after = features.substring(at + tag.length).trimStart('\'', '"', ' ', '=')
        return !after.startsWith("0") && !after.startsWith("off")
    }

    /**
     * The parts of the text that look different from the rest (rule 17). The text is cut where
     * its character styles change. Each piece is drawn the way Android draws it: every style of
     * the piece changes a copy of the view's paint, and the span says how the copy differs.
     */
    private fun spans(
        paint: TextPaint,
        color: Int,
        text: Spanned,
        end: Int,
        offsets: Offsets,
        react: Boolean = false,
    ): List<Map<String, Any?>>? {
        var spans: ArrayList<Map<String, Any?>>? = null
        var from = 0
        while (from < end) {
            var to = text.nextSpanTransition(from, end, CharacterStyle::class.java).coerceAtMost(end)
            // The lines React Native draws itself start and end where its own spans do.
            if (react) to = ReactTextLines.next(text, from, to)
            if (to <= from) break
            val styles = text.getSpans(from, to, CharacterStyle::class.java)
            val lines = if (react) ReactTextLines.at(text, from, to) else null
            if (styles.isNotEmpty() || lines != null) {
                if (spans == null) {
                    base.set(paint)
                    base.color = color
                }
                work.set(base)
                var link = false
                for (style in styles) {
                    try {
                        style.updateDrawState(work)
                    } catch (_: Throwable) {
                        // An app's own span that fails changes nothing.
                    }
                    // React Native makes a clickable span of every text with `onPress`, and draws
                    // it no different: that is no link (feature spec 010, rule 24).
                    if (style is ClickableSpan && !ReactTextLines.isReacts(style)) link = true
                }
                val differs = difference(lines)
                val start = offsets.start(from)
                val stop = offsets.end(to)
                if (stop > start && (differs != null || link)) {
                    val span = linkedMapOf<String, Any?>("start" to start, "end" to stop)
                    if (differs != null) span["style"] = differs
                    if (link) span["link"] = true
                    (spans ?: ArrayList<Map<String, Any?>>().also { spans = it }).add(span)
                }
            }
            from = to
        }
        return spans
    }

    /** How [work] differs from [base], as the style of a span. Null when it does not. */
    private fun difference(lines: ReactTextLines.Lines? = null): Map<String, Any?>? {
        val map = LinkedHashMap<String, Any?>()
        // A piece whose letters a gradient of its own fills has that gradient's first color
        // (specs/format/wireframes.md#gradients, rule 4), where Android lets it be read.
        val shader = work.shader
        val gradient = if (shader != null && shader !== base.shader) PaintGradients.of(shader) else null
        if (gradient != null) {
            map["color"] = PathData.hex(gradient.first)
        } else if (work.color != base.color) {
            map["color"] = PathData.hex(work.color)
        }
        if (work.textSize != base.textSize) map["fontSize"] = points(work.textSize)
        val weight = weight(work)
        if (weight != weight(base)) map["fontWeight"] = weight
        if (italic(work) && !italic(base)) map["fontStyle"] = "italic"
        val family = SystemTypefaces.family(work.typeface)
        if (family != null && family != (SystemTypefaces.family(base.typeface) ?: "sans-serif")) map["fontFamily"] = family
        val spacing = round2(work.letterSpacing * work.textSize / density)
        if (spacing != round2(base.letterSpacing * base.textSize / density)) map["letterSpacing"] = spacing
        val underline = work.isUnderlineText || lines?.underline == true
        val strike = work.isStrikeThruText || lines?.strike == true
        if (underline != base.isUnderlineText ||
            strike != base.isStrikeThruText
        ) {
            decoration(underline, strike)?.let { map["textDecoration"] = it }
        }
        if (lines != null) {
            lines.style?.let { map["textDecorationStyle"] = it }
            if (Color.alpha(lines.color) != 0) map["textDecorationColor"] = PathData.hex(lines.color)
        }
        if (work.bgColor != base.bgColor && Color.alpha(work.bgColor) != 0) map["backgroundColor"] = PathData.hex(work.bgColor)
        // A shadow of the piece's own. Android says what shadow a paint has from Android 10.
        if (Build.VERSION.SDK_INT >= 29) {
            val radius = work.shadowLayerRadius
            val shadowColor = work.shadowLayerColor
            if (radius > 0f && Color.alpha(shadowColor) != 0 &&
                (
                    radius != base.shadowLayerRadius || shadowColor != base.shadowLayerColor || work.shadowLayerDx != base.shadowLayerDx ||
                        work.shadowLayerDy != base.shadowLayerDy
                )
            ) {
                map["textShadow"] = shadow(radius, work.shadowLayerDx, work.shadowLayerDy, shadowColor)
            }
        }
        val variant = variant(work)
        if (variant != null && variant != variant(base)) map["fontVariant"] = variant
        return map.takeIf { it.isNotEmpty() }
    }

    private fun weight(paint: Paint): Int {
        val typeface = paint.typeface
        val weight =
            when {
                typeface == null -> 400
                Build.VERSION.SDK_INT >= 28 -> typeface.weight
                typeface.isBold -> 700
                else -> 400
            }
        // A font with no bold of its own is made bold by drawing it thicker.
        return if (paint.isFakeBoldText && weight < 600) 700 else weight
    }

    /** A font with no italic of its own is slanted by the paint. */
    private fun italic(paint: Paint): Boolean = paint.typeface?.isItalic == true || paint.textSkewX < 0f

    private fun decoration(paint: Paint): String? = decoration(paint.isUnderlineText, paint.isStrikeThruText)

    private fun decoration(
        underline: Boolean,
        strike: Boolean,
    ): String? =
        when {
            underline && strike -> "underline line-through"
            underline -> "underline"
            strike -> "line-through"
            else -> null
        }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = Math.round(pixels / density * 10f) / 10f

    /** Letter spacing is added at every letter, so it keeps two decimal places. */
    private fun round2(value: Float): Float = Math.round(value * 100f) / 100f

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

    private val letterBounds = android.graphics.Rect()

    private companion object {
        const val DEFAULT_FONT_SIZE = 14f
        const val BLUR_DEVIATION = 0.57735f

        /** How many wireframes the drawable of one span may be. More are left out. */
        const val MOST_PIECES = 4

        /** How far, in pixels, letters may reach past an edge and still count as inside it. */
        const val EDGE = 0.5f

        /** The most path data a drawing may hold, in characters (specs/format/wireframes.md, "Drawings", rule 7). */
        const val MOST_PATH_DATA = 10_000
    }
}

/**
 * The letters of an icon font: the characters of Unicode's three private use areas, which have
 * no meaning of their own and no shape in any font but the app's (feature spec 007, rule 44).
 */
internal object IconLetters {
    /** True when [text] has letters and every one is a private use character. */
    fun only(text: CharSequence): Boolean {
        if (text.isEmpty()) return false
        var index = 0
        while (index < text.length) {
            val point = Character.codePointAt(text, index)
            if (!(point in 0xE000..0xF8FF || point in 0xF0000..0xFFFFD || point in 0x100000..0x10FFFD)) return false
            index += Character.charCount(point)
        }
        return true
    }
}

/**
 * The side the lines of [line]'s paragraph sit on in [view]'s [layout]: from the paragraph's
 * alignment and direction (feature spec 007, rule 16). Null for the left, which is the format's
 * default.
 */
internal fun textSide(
    view: TextView,
    layout: Layout,
    line: Int,
): String? = textSide(layout, line, Build.VERSION.SDK_INT >= 26 && view.justificationMode == Layout.JUSTIFICATION_MODE_INTER_WORD)

/**
 * The side [hint] sits on in [view], whose empty text is laid out in [layout]: as [textSide] says,
 * in the direction the view's text direction gives the hint's own letters. An empty string for the
 * left, the default; null when it cannot be told, before Android 10, which has no way to ask.
 */
internal fun hintSide(
    view: TextView,
    layout: Layout,
    hint: CharSequence,
): String? {
    if (Build.VERSION.SDK_INT < 29) return null
    val alignment =
        try {
            layout.getParagraphAlignment(0)
        } catch (_: RuntimeException) {
            return null
        }
    val rtl =
        try {
            view.textDirectionHeuristic.isRtl(hint, 0, hint.length)
        } catch (_: RuntimeException) {
            return null
        }
    return side(alignment, rtl) ?: ""
}

/** The same, for a [layout] that is drawn with no `TextView`: [justified] says that its lines are justified. */
internal fun textSide(
    layout: Layout,
    line: Int,
    justified: Boolean,
): String? {
    if (justified) return "justify"
    val alignment =
        try {
            layout.getParagraphAlignment(line)
        } catch (_: RuntimeException) {
            return null
        }
    return side(alignment, layout.getParagraphDirection(line) == Layout.DIR_RIGHT_TO_LEFT)
}

/** The format's side of a paragraph with [alignment] in the direction [rtl] says, or null for the left. */
private fun side(
    alignment: Layout.Alignment,
    rtl: Boolean,
): String? =
    if (alignment == Layout.Alignment.ALIGN_NORMAL) {
        (if (rtl) "right" else null)
    } else if (alignment == Layout.Alignment.ALIGN_OPPOSITE) {
        (if (rtl) null else "right")
    } else if (alignment == Layout.Alignment.ALIGN_CENTER) {
        "center"
    } else if (alignment.name == "ALIGN_RIGHT") {
        // Android has two more alignments that are not part of the SDK: a side, whatever the direction.
        "right"
    } else {
        null
    }

/**
 * Moves what every letter of a text shares from its spans to its style. React Native gives each
 * piece of a text its color, its size and its font in spans of its own, also where the whole text
 * has one (feature spec 010, rule 5): a key that each span has with the same value, where the
 * spans cover the text without a gap, is the text's style. A background is not, since it colors
 * the letters and not the text's box. A span left with no style and no link is dropped.
 */
internal object SharedSpanStyle {
    fun hoist(
        spans: List<Map<String, Any?>>?,
        length: Int,
        style: MutableMap<String, Any?>,
    ): List<Map<String, Any?>>? {
        if (spans.isNullOrEmpty() || length <= 0) return spans
        // The spans are in the order of the text, one after the other.
        var at = 0
        for (span in spans) {
            if (span["start"] != at) return spans
            at = span["end"] as? Int ?: return spans
        }
        if (at != length) return spans
        @Suppress("UNCHECKED_CAST")
        val first = spans[0]["style"] as? Map<String, Any?> ?: return spans
        val shared =
            first.filter { (key, value) -> key != "backgroundColor" && spans.all { (it["style"] as? Map<*, *>)?.get(key) == value } }
        if (shared.isEmpty()) return spans
        style.putAll(shared)
        val left = ArrayList<Map<String, Any?>>(spans.size)
        for (span in spans) {
            val own = (span["style"] as Map<*, *>).filterKeys { it !is String || !shared.containsKey(it) }
            if (own.isEmpty() && span["link"] != true) continue
            val copy = LinkedHashMap<String, Any?>(span)
            if (own.isEmpty()) copy.remove("style") else copy["style"] = own
            left.add(copy)
        }
        return left.takeIf { it.isNotEmpty() }
    }
}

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

/**
 * Tells which of the four font families a typeface is: the system's font for `sans-serif`,
 * `serif`, `monospace` or `cursive`, upright, bold, italic or both (feature spec 007, rule 16).
 * Android hands out the same typeface each time it is asked for one of these, so a typeface is
 * looked up by what it is. Any other font, such as one the app brings, has no family here.
 */
internal object SystemTypefaces {
    private val families: Map<Typeface, String> by lazy {
        val map = HashMap<Typeface, String>()
        // sans-serif comes last: a device that lacks one of the others answers with its default font.
        for (family in arrayOf("cursive", "monospace", "serif", "sans-serif")) {
            for (style in 0..3) {
                try {
                    map[Typeface.create(family, style)] = family
                } catch (_: Throwable) {
                }
            }
        }
        map[Typeface.MONOSPACE] = "monospace"
        map[Typeface.SERIF] = "serif"
        map[Typeface.SANS_SERIF] = "sans-serif"
        map[Typeface.DEFAULT] = "sans-serif"
        map[Typeface.DEFAULT_BOLD] = "sans-serif"
        map
    }

    fun family(typeface: Typeface?): String? = if (typeface == null) "sans-serif" else families[typeface]
}

package io.rrmobile.kmp.compose.internal.text

import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.PlaceholderVerticalAlign
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.style.TextOverflow
import io.rrmobile.kmp.compose.internal.NodePrivacy
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.internal.Privacy
import io.rrmobile.kmp.internal.Wireframe

private const val ELLIPSIS = "\u2026"

internal fun layoutOf(semantics: SemanticsConfiguration): TextLayoutResult? {
    val action = semantics.getOrNull(SemanticsActions.GetTextLayoutResult)?.action ?: return null
    val results = ArrayList<TextLayoutResult>()
    return try {
        if (action(results)) results.firstOrNull() else null
    } catch (_: Throwable) {
        null
    }
}

/** What a text's layout says of the text as the screen showed it. Offsets are into [text]. */
private class TextRead(
    val text: String,
    val breaks: List<Int>,
    val spans: List<Map<String, Any?>>,
    val slots: List<InlineSlot>,
)

/** Reads a text: what the screen showed of it, its lines, its spans and its inline views. */
internal class TextReader(
    private val state: ReadState,
    private val styles: TextStyles,
    private val inputs: InputReader,
) {
    private val scale get() = state.scale
    private val privacy get() = state.privacy

    /**
     * What a text wireframe says, into [props] and [style]. [input] is what was typed in the input
     * around it. The views Compose placed among its letters are taken out of [children].
     */
    fun into(
        semantics: SemanticsConfiguration?,
        texts: List<AnnotatedString>,
        info: LayoutInfo,
        node: NodePrivacy,
        input: TypedText?,
        children: MutableList<Wireframe>,
        props: MutableMap<String, Any?>,
        style: MutableMap<String, Any?>,
    ) {
        val layout = semantics?.let { layoutOf(it) }
        val whole = layout?.layoutInput?.text?.text ?: texts.joinToString("\n") { it.text }
        val read = if (layout != null) readText(layout, whole, info, style) else null
        // What the screen showed: the text the device cut short, with U+FFFC for each inline view.
        val shown = read?.text ?: whole
        val repeats = input != null && inputs.repeats(info, whole, input, node)
        // Not with the app's function: it is written for a whole value, and one that leaves the
        // last sign would leave every box of a code.
        val (text, masked) =
            if (repeats) {
                Privacy.defaultTextMask(shown) to true
            } else {
                privacy.text(shown, node.markers, node.identifier, node.sensitive, node.around, whole)
            }
        props["text"] = text
        if (masked) props["masked"] = true
        // Offsets into the text only mean something while the masked text has the same
        // length (specs/format/wireframes.md, "Masked text").
        if (read != null && text.length == shown.length) {
            props["lineBreaks"] = read.breaks
            if (read.spans.isNotEmpty()) props["spans"] = read.spans
            // Each inline box stands on a U+FFFC character, which the built-in mask leaves in place.
            val slots = read.slots
            if (slots.isNotEmpty() &&
                slots.all { text.getOrNull(it.offset) == InlineText.OBJECT }
            ) {
                props["inline"] = inline(slots, children)
            }
        }
        // Only a view and an input hold other wireframes. What Compose placed among the
        // letters is in the inline boxes, and belongs to the text.
        children.clear()
    }

    private fun wrapsByMistake(layout: TextLayoutResult): Boolean = !layout.layoutInput.softWrap && layout.lineCount > 1

    private fun overlaps(
        ranges: List<Pair<Int, Int>>,
        start: Int,
    ): Boolean = ranges.isNotEmpty() && start < ranges.last().second

    /**
     * Reads a text's style into [style], and the text as the screen showed it: cut short where
     * the device cut it, with its line breaks, its spans and the places it left for inline views
     * (specs/platforms/android.md, "Boxes of one view", rules 4, 7 and 12).
     */
    private fun readText(
        layout: TextLayoutResult,
        whole: String,
        info: LayoutInfo,
        style: MutableMap<String, Any?>,
    ): TextRead {
        val input = layout.layoutInput
        val fontSize = styles.textStyle(layout, info, style)
        val overflow = input.overflow
        if (layout.hasVisualOverflow && overflow == TextOverflow.Clip) style["clip"] = true
        val ellipsis =
            overflow == TextOverflow.Ellipsis || overflow == TextOverflow.StartEllipsis || overflow == TextOverflow.MiddleEllipsis
        val cut =
            try {
                shownText(layout, whole, ellipsis)
            } catch (_: Throwable) {
                null
            }?.let { TextCut.between(whole, it) }
        // A text that does not wrap and ends in an ellipsis is one line on the screen. The layout
        // Compose hands out for it wrapped: where the screen cut it cannot be read, so the text
        // is recorded in full and cut at the edge of its box.
        if (cut == null && ellipsis && wrapsByMistake(layout)) style["clip"] = true
        var text = cut?.shown ?: whole

        // Inline content: Compose keeps a text in place of each view it places among the letters,
        // and draws the view there. The text is not shown, so one U+FFFC stands for it.
        val places = ArrayList<InlineSlot>(0)
        val ranges = ArrayList<Pair<Int, Int>>(0)
        val rects = if (input.placeholders.isEmpty()) emptyList() else layout.placeholderRects
        for ((index, placeholder) in input.placeholders.withIndex()) {
            // A place the device did not show has no rectangle.
            val rect = rects.getOrNull(index) ?: continue
            val start = cut?.start(placeholder.start) ?: placeholder.start
            val end = cut?.end(placeholder.end) ?: placeholder.end
            if (end <= start || end > text.length || overlaps(ranges, start)) continue
            ranges.add(start to end)
            places.add(
                InlineSlot(
                    start,
                    (rect.left / scale).toDouble(),
                    (rect.top / scale).toDouble(),
                    (rect.width / scale).toDouble(),
                    (rect.height / scale).toDouble(),
                    verticalAlign(placeholder.item.placeholderVerticalAlign),
                ),
            )
        }
        val objects = if (ranges.isEmpty()) null else InlineText(ranges)
        var slots: List<InlineSlot> = places
        if (objects != null) {
            text = objects.text(text)
            slots =
                places.mapIndexed { index, slot ->
                    InlineSlot(objects.start(ranges[index].first), slot.x, slot.y, slot.width, slot.height, slot.verticalAlign)
                }
        }

        var breaks: List<Int> =
            if (input.softWrap) {
                (1 until layout.lineCount).map { layout.getLineStart(it) }
            } else {
                // A text that does not wrap has a new line only after a newline character. The layout
                // Compose hands out for a plain one is made again at the width of the box, and wraps there.
                newlineBreaks(whole, if (ellipsis) 1 else input.maxLines)
            }
        if (cut != null) breaks = breaks.filter { it <= cut.from }
        if (objects != null) breaks = breaks.map { objects.start(it) }.distinct()

        fun start(offset: Int): Int = (cut?.start(offset) ?: offset).let { objects?.start(it) ?: it }

        fun end(offset: Int): Int = (cut?.end(offset) ?: offset).let { objects?.end(it) ?: it }
        val annotated = input.text
        val spans = ArrayList<MutableMap<String, Any?>>()
        try {
            for (range in annotated.getLinkAnnotations(0, annotated.length)) {
                val from = start(range.start)
                val to = end(range.end)
                // A span that lies in what was left out is dropped.
                if (to <= from) continue
                val span = linkedMapOf<String, Any?>("start" to from, "end" to to)
                range.item.styles
                    ?.style
                    ?.let { styles.spanStyle(it, input.density, fontSize) }
                    ?.takeIf { it.isNotEmpty() }
                    ?.let { span["style"] = it }
                span["link"] = true
                spans.add(span)
            }
        } catch (_: Throwable) {
            // A text whose links cannot be read keeps its other spans.
        }
        val links = spans.size
        for (range in annotated.spanStyles) {
            val look = styles.spanStyle(range.item, input.density, fontSize)
            val from = start(range.start)
            val to = end(range.end)
            if (look.isEmpty() || to <= from) continue
            // Compose lays a link out with its style as an ordinary span over the same range.
            // That span and the link are one span here.
            val link = (0 until links).map { spans[it] }.firstOrNull { it["start"] == from && it["end"] == to }
            if (link != null && (link["style"] == null || link["style"] == look)) {
                link.remove("link")
                link["style"] = look
                link["link"] = true
                continue
            }
            spans.add(linkedMapOf("start" to from, "end" to to, "style" to look))
        }
        return TextRead(text, breaks, spans.sortedBy { it["start"] as Int }, slots)
    }
}

/**
 * The text as the screen showed it, or `null` when that is the whole text or cannot be read.
 * With an ellipsis, it is the letters before the ellipsis and the ellipsis: where Compose
 * draws with Skia the ellipsis is at the end, also when the app asked for one at the start
 * or in the middle. A text that may have only so many lines stops at the end of its last line.
 */
private fun shownText(
    layout: TextLayoutResult,
    whole: String,
    ellipsis: Boolean,
): String? {
    val input = layout.layoutInput
    if (!input.softWrap) {
        if (!ellipsis) {
            // Its lines are what its newline characters make.
            if (input.maxLines == Int.MAX_VALUE) return null
            var lines = 1
            var at = whole.indexOf('\n')
            while (at >= 0 && lines < input.maxLines) {
                lines++
                at = whole.indexOf('\n', at + 1)
            }
            return if (at >= 0) whole.substring(0, at) else null
        }
        // One line on the screen. A layout of more lines is not the screen's.
        if (layout.lineCount != 1) return null
    }
    val lines = layout.lineCount
    if (lines <= 0 || !layout.multiParagraph.didExceedMaxLines) return null
    val end = layout.getLineEnd(lines - 1).coerceIn(0, whole.length)
    return if (ellipsis && layout.isLineEllipsized(lines - 1)) whole.substring(0, end) + ELLIPSIS else whole.substring(0, end)
}

/** Where each line after the first begins in a text that breaks only at newline characters. */
private fun newlineBreaks(
    text: String,
    maxLines: Int,
): List<Int> {
    val breaks = ArrayList<Int>()
    var from = text.indexOf('\n')
    while (from >= 0 && from + 1 < text.length && breaks.size + 1 < maxLines) {
        breaks.add(from + 1)
        from = text.indexOf('\n', from + 1)
    }
    return breaks
}

private fun verticalAlign(align: PlaceholderVerticalAlign): String? =
    when (align) {
        PlaceholderVerticalAlign.Top -> "top"

        PlaceholderVerticalAlign.Bottom -> "bottom"

        PlaceholderVerticalAlign.Center -> "center"

        PlaceholderVerticalAlign.TextTop -> "textTop"

        PlaceholderVerticalAlign.TextBottom -> "textBottom"

        PlaceholderVerticalAlign.TextCenter -> "textCenter"

        // `AboveBaseline` is the format's `baseline`, which is left out.
        else -> null
    }

/**
 * The inline boxes of a text: each of its [slots], with the views Compose placed in it. The
 * views are laid out over the text, in the place the text left for them, and are positioned
 * in their box (specs/format/wireframes.md, "Inline content").
 */
private fun inline(
    slots: List<InlineSlot>,
    children: List<Wireframe>,
): List<Map<String, Any?>> {
    val held = List(slots.size) { ArrayList<Wireframe>(1) }
    for (child in children) {
        val x = child.x + child.width / 2
        val y = child.y + child.height / 2
        val index =
            slots.indexOfFirst { x >= it.x - 0.5 && x <= it.x + it.width + 0.5 && y >= it.y - 0.5 && y <= it.y + it.height + 0.5 }
        if (index < 0) continue
        child.x -= slots[index].x
        child.y -= slots[index].y
        held[index].add(child)
    }
    return slots.mapIndexed { index, slot ->
        val box =
            linkedMapOf<String, Any?>(
                "offset" to slot.offset,
                "width" to Wireframe.point(slot.width),
                "height" to Wireframe.point(slot.height),
            )
        slot.verticalAlign?.let { box["verticalAlign"] = it }
        if (held[index].isNotEmpty()) box["children"] = held[index].map { it.toMap() }
        box
    }
}

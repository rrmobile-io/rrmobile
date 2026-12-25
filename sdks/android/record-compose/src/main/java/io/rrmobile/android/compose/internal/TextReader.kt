package io.rrmobile.android.compose.internal

import android.text.Layout
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorProducer
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.Paragraph
import androidx.compose.ui.text.PlaceholderVerticalAlign
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.font.GenericFontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.isSpecified
import io.rrmobile.android.internal.InlineSlot
import io.rrmobile.android.internal.InlineText
import io.rrmobile.android.internal.Reflection
import io.rrmobile.android.internal.Wireframe
import java.util.WeakHashMap
import kotlin.math.abs

/**
 * Reads how a text looks: its style, where its lines break and which parts
 * are styled differently. Everything comes from the text's layout result,
 * which Compose hands out through a public semantics action. Four things are
 * read from private fields: a color given as a function, a gradient, the size Compose
 * chose for a text that is sized to fit its box, and the text as the screen
 * showed it where the device cut it short.
 *
 * Asking for the layout result is slow: for a plain text Compose lays the whole text out again
 * on every call. So what was read from it is kept for each text, and used again while the text,
 * its modifiers and its size are the same. On a screen of cards that took a reading from about
 * 4 ms to under 1 ms (MeasureTest).
 */
internal class TextReader(
    private val styles: StyleReader,
    private val reflection: Reflection,
) {
    private val results = ArrayList<TextLayoutResult>(1)

    /** What the last reading of one text found, and what it depended on. */
    private class Kept(
        val text: String?,
        val modifiers: Array<Any>,
        val size: IntSize,
        val density: Float,
        val fontScale: Float,
        val direction: LayoutDirection,
        /** The style without the color, when the color comes from a function. */
        val style: Map<String, Any?>,
        val colorIsProduced: Boolean,
        /** Which modifier sizes the text to fit its box, or -1, and the size that was read from it. */
        val fittedBy: Int,
        val fittedSize: TextUnit,
        /** The text as the screen showed it, when the device cut it short. */
        val shown: String?,
        val lineBreaks: List<Int>?,
        val spans: List<Map<String, Any?>>?,
        val slots: List<InlineSlot>?,
    ) {
        fun holdsFor(
            text: String?,
            modifiers: List<ModifierInfo>,
            node: LayoutInfo,
        ): Boolean {
            if (text != this.text || modifiers.size != this.modifiers.size || node.coordinates.size != size) return false
            if (node.density.density != density || node.density.fontScale != fontScale || node.layoutDirection != direction) return false
            for (index in modifiers.indices) {
                val modifier = modifiers[index].modifier
                val kept = this.modifiers[index]
                if (modifier !== kept && modifier != kept) return false
            }
            return true
        }
    }

    private val kept = WeakHashMap<Any, Kept>()

    /** [withLayout] is false for an input, whose line breaks and spans are not recorded. */
    fun read(
        node: LayoutInfo,
        semantics: SemanticsConfiguration,
        modifiers: List<ModifierInfo>,
        wireframe: Wireframe,
        target: MutableMap<String, Any?>,
        withLayout: Boolean = true,
    ) {
        if (withLayout) {
            val known = kept[node]
            // A text that is sized to fit can get another size in a box that stays the same.
            if (known != null && known.holdsFor(wireframe.text, modifiers, node) &&
                (known.fittedBy < 0 || fittedSize(modifiers[known.fittedBy]) == known.fittedSize)
            ) {
                // A color given as a function can change without anything else changing.
                if (known.colorIsProduced) writeColor(producedColor(modifiers), target)
                target.putAll(known.style)
                if (known.shown != null) {
                    wireframe.wholeText = wireframe.text
                    wireframe.text = known.shown
                }
                wireframe.lineBreaks = known.lineBreaks
                wireframe.spans = known.spans
                wireframe.slots = known.slots
                return
            }
        }
        val style = LinkedHashMap<String, Any?>()
        results.clear()
        try {
            semantics.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(results)
        } catch (_: Throwable) {
        }
        val layout = results.firstOrNull()
        results.clear()
        if (layout == null) {
            if (withLayout) kept.remove(node)
            return
        }
        val input = layout.layoutInput
        val fontScale = node.density.fontScale
        val textStyle = input.style

        val colorIsProduced = !textStyle.color.isSpecified
        // A color in the text style is kept with the style. One given as a function is read at every reading.
        if (colorIsProduced) writeColor(producedColor(modifiers), target) else writeColor(textStyle.color, style)
        // The style says the size the app wrote. A text that is sized to fit was drawn at another.
        val fittedBy = modifiers.indexOfFirst { reflection.get(it.modifier, "autoSize") != null }
        val fittedSize = if (fittedBy >= 0) fittedSize(modifiers[fittedBy]) else TextUnit.Unspecified
        val drawnSize = if (fittedSize.isSpecified) fittedSize else textStyle.fontSize
        val fontSize = fontSize(drawnSize, fontScale, DEFAULT_FONT_SIZE * fontScale) ?: (DEFAULT_FONT_SIZE * fontScale)
        if (round1(fontSize) != DEFAULT_FONT_SIZE) style["fontSize"] = round1(fontSize)
        writeFont(textStyle.fontWeight, textStyle.fontStyle, textStyle.fontFamily, textStyle.textDecoration, style)
        when (textStyle.textAlign) {
            TextAlign.Center -> {
                style["textAlign"] = "center"
            }

            TextAlign.Justify -> {
                style["textAlign"] = "justify"
            }

            TextAlign.Right -> {
                style["textAlign"] = "right"
            }

            TextAlign.Start -> {
                if (input.layoutDirection == LayoutDirection.Rtl) style["textAlign"] = "right"
            }

            TextAlign.End -> {
                if (input.layoutDirection == LayoutDirection.Ltr) style["textAlign"] = "right"
            }

            else -> {
                if (textStyle.textAlign == TextAlign.Unspecified &&
                    input.layoutDirection == LayoutDirection.Rtl
                ) {
                    style["textAlign"] = "right"
                }
            }
        }
        var lineHeight = fontSize(textStyle.lineHeight, fontScale, fontSize)
        if (withLayout && lineHeight != null && layout.lineCount == 1) {
            // Compose does not make the only line of a text lower than its letters, whatever line
            // height the style asks for. What is recorded is the line on the screen.
            val shown = (layout.getLineBottom(0) - layout.getLineTop(0)) / node.density.density
            if (shown > 0f && abs(shown - lineHeight) >= 0.5f) lineHeight = shown
        }
        lineHeight?.let { style["lineHeight"] = round1(it) }
        fontSize(textStyle.letterSpacing, fontScale, fontSize)?.let { round2(it) }?.takeIf { it != 0f }?.let { style["letterSpacing"] = it }
        shadow(textStyle.shadow, node.density.density)?.let { style["textShadow"] = it }
        // What the screen drew is in the layout the text's node keeps. The layout Compose hands
        // out for a plain text is made again, at the widest the text could have been.
        val drawn = if (withLayout) drawn(modifiers) else null
        // Compose draws a text that does not fit its box inside the box, unless it is told not to.
        if (drawn != null && drawn.sticksOut && input.overflow == TextOverflow.Clip) style["clip"] = true
        // A text filled with a gradient. Compose spreads it over the area the text was laid out in.
        textStyle.brush?.takeIf { it !is SolidColor }?.let { brush ->
            val gradient =
                drawn?.let {
                    styles.gradient(brush, textStyle.alpha.takeUnless { a -> a.isNaN() } ?: 1f, it.painted, node.coordinates.size)
                }
            if (gradient != null) {
                style["colorGradient"] = gradient
            } else {
                styles.firstColor(brush, 1f)?.let { style["color"] = it }
            }
        }

        target.putAll(style)
        if (!withLayout) return
        val whole = input.text.text
        // Only a text with an ellipsis or with a most number of lines can have lost letters.
        val cut =
            if (drawn != null &&
                ((input.overflow != TextOverflow.Clip && input.overflow != TextOverflow.Visible) || input.maxLines != Int.MAX_VALUE)
            ) {
                shownText(
                    drawn.platform,
                    if (!input.softWrap && input.overflow != TextOverflow.Clip &&
                        input.overflow != TextOverflow.Visible
                    ) {
                        1
                    } else {
                        input.maxLines
                    },
                )?.let { TextCut.between(whole, it) }
            } else {
                null
            }
        if (cut != null) {
            wireframe.wholeText = wireframe.text
            wireframe.text = cut.shown
        }
        // Inline content: Compose keeps a text in place of each view it places among the letters,
        // and draws the view there. The text is not shown, so one U+FFFC stands for it.
        val density = node.density.density
        val slots = ArrayList<InlineSlot>(0)
        val ranges = ArrayList<Pair<Int, Int>>(0)
        val rects = if (input.placeholders.isEmpty()) emptyList() else layout.placeholderRects
        for ((index, placeholder) in input.placeholders.withIndex()) {
            val rect = rects.getOrNull(index) ?: continue
            val start = cut?.start(placeholder.start) ?: placeholder.start
            val end = cut?.end(placeholder.end) ?: placeholder.end
            if (end <= start || (ranges.isNotEmpty() && start < ranges.last().second)) continue
            ranges += start to end
            slots +=
                InlineSlot(
                    start,
                    round1(rect.left / density),
                    round1(rect.top / density),
                    round1(rect.width / density),
                    round1(rect.height / density),
                    verticalAlign(placeholder.item.placeholderVerticalAlign),
                )
        }
        val objects = if (ranges.isEmpty()) null else InlineText(ranges)
        if (objects != null) {
            if (wireframe.wholeText == null) wireframe.wholeText = wireframe.text
            wireframe.text = wireframe.text?.let(objects::text)
            wireframe.slots =
                slots.mapIndexed { index, slot ->
                    InlineSlot(objects.start(ranges[index].first), slot.x, slot.y, slot.width, slot.height, slot.verticalAlign)
                }
        }
        val breaks =
            if (input.softWrap) {
                (1 until layout.lineCount).map { layout.getLineStart(it) }
            } else {
                // A text that does not wrap has a new line only after a newline character. The layout
                // Compose hands out for it is made again at the width of the box, and wraps there.
                newlineBreaks(whole, input.maxLines)
            }.let { all -> if (cut == null) all else all.filter { it <= cut.from } }
                .let { all -> if (objects == null) all else all.map(objects::start).distinct() }
        // An empty list says the text was on one line (specs/format/wireframes.md#line-breaks).
        wireframe.lineBreaks = breaks

        val text = input.text
        val spans = ArrayList<Pair<Int, MutableMap<String, Any?>>>()
        try {
            for (range in text.getLinkAnnotations(0, text.length)) {
                val start = (cut?.start(range.start) ?: range.start).let { objects?.start(it) ?: it }
                val end = (cut?.end(range.end) ?: range.end).let { objects?.end(it) ?: it }
                if (end <= start) continue
                val span = linkedMapOf<String, Any?>("start" to start, "end" to end)
                range.item.styles
                    ?.style
                    ?.let { spanStyle(it, fontScale, fontSize, node.density.density) }
                    ?.takeIf { it.isNotEmpty() }
                    ?.let { span["style"] = it }
                span["link"] = true
                spans += start to span
            }
        } catch (_: Throwable) {
        }
        val links = spans.size
        for (range in text.spanStyles) {
            val spanStyle = spanStyle(range.item, fontScale, fontSize, node.density.density)
            val start = (cut?.start(range.start) ?: range.start).let { objects?.start(it) ?: it }
            val end = (cut?.end(range.end) ?: range.end).let { objects?.end(it) ?: it }
            if (spanStyle.isEmpty() || end <= start) continue
            // Compose lays a link out with its style as an ordinary span over the same range.
            // That span and the link are one span here.
            val link = (0 until links).map { spans[it].second }.firstOrNull { it["start"] == start && it["end"] == end }
            if (link != null && (link["style"] == null || link["style"] == spanStyle)) {
                link.remove("link")
                link["style"] = spanStyle
                link["link"] = true
                continue
            }
            spans += start to linkedMapOf("start" to start, "end" to end, "style" to spanStyle)
        }
        if (spans.isNotEmpty()) wireframe.spans = spans.sortedBy { it.first }.map { it.second }
        kept[node] =
            Kept(
                wireframe.wholeText ?: wireframe.text,
                Array(modifiers.size) { modifiers[it].modifier },
                node.coordinates.size,
                node.density.density,
                fontScale,
                node.layoutDirection,
                style,
                colorIsProduced,
                fittedBy,
                fittedSize,
                if (cut != null || objects != null) wireframe.text else null,
                wireframe.lineBreaks,
                wireframe.spans,
                wireframe.slots,
            )
    }

    private fun verticalAlign(align: PlaceholderVerticalAlign): String? =
        when (align) {
            PlaceholderVerticalAlign.Top -> "top"
            PlaceholderVerticalAlign.Bottom -> "bottom"
            PlaceholderVerticalAlign.Center -> "center"
            PlaceholderVerticalAlign.TextTop -> "textTop"
            PlaceholderVerticalAlign.TextBottom -> "textBottom"
            PlaceholderVerticalAlign.TextCenter -> "textCenter"
            else -> null
        }

    private fun writeColor(
        color: Color?,
        style: MutableMap<String, Any?>,
    ) {
        color?.let { styles.hex(it, 1f) }?.takeIf { it != "#000000" }?.let { style["color"] = it }
    }

    private fun spanStyle(
        span: SpanStyle,
        fontScale: Float,
        baseFontSize: Float,
        density: Float,
    ): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        if (span.color.isSpecified) {
            styles.hex(span.color, 1f)?.let { map["color"] = it }
        } else {
            // A span filled with a gradient has the gradient's first color.
            span.brush?.let { brush -> styles.firstColor(brush, span.alpha.takeUnless { it.isNaN() } ?: 1f)?.let { map["color"] = it } }
        }
        val spanFontSize = fontSize(span.fontSize, fontScale, baseFontSize)
        spanFontSize?.let { map["fontSize"] = round1(it) }
        // An em of letter spacing is an em of the span's own font size.
        fontSize(span.letterSpacing, fontScale, spanFontSize ?: baseFontSize)?.let { map["letterSpacing"] = round2(it) }
        writeFont(span.fontWeight, span.fontStyle, span.fontFamily, span.textDecoration, map, defaults = false)
        if (span.background.isSpecified) styles.hex(span.background, 1f)?.let { map["backgroundColor"] = it }
        shadow(span.shadow, density)?.let { map["textShadow"] = it }
        return map
    }

    /** A shadow behind the letters, in points. Null for none, and for one that cannot be seen. */
    private fun shadow(
        shadow: Shadow?,
        density: Float,
    ): Map<String, Any?>? {
        if (shadow == null || shadow == Shadow.None || !shadow.color.isSpecified) return null
        val color = styles.hex(shadow.color, 1f) ?: return null
        val map = linkedMapOf<String, Any?>("color" to color)
        if (shadow.offset.isSpecified) {
            round1(shadow.offset.x / density).takeIf { it != 0f }?.let { map["offsetX"] = it }
            round1(shadow.offset.y / density).takeIf { it != 0f }?.let { map["offsetY"] = it }
        }
        // Android blurs a radius r with a standard deviation of 0.57735 r + 0.5 pixels. The
        // format's blur is twice the standard deviation, as CSS has it.
        val deviation = if (shadow.blurRadius > 0f) BLUR_DEVIATION * shadow.blurRadius + 0.5f else 0f
        map["blur"] = round1(2f * deviation / density)
        return map
    }

    private fun writeFont(
        weight: FontWeight?,
        fontStyle: FontStyle?,
        family: FontFamily?,
        decoration: TextDecoration?,
        map: MutableMap<String, Any?>,
        defaults: Boolean = true,
    ) {
        // For the whole text a default is left out. A span says what differs, so there a value is always written.
        weight?.weight?.takeIf { !defaults || it != 400 }?.let { map["fontWeight"] = it }
        if (fontStyle == FontStyle.Italic) map["fontStyle"] = "italic"
        (family as? GenericFontFamily)?.name?.takeIf { !defaults || it != "sans-serif" }?.let { map["fontFamily"] = it }
        if (decoration != null) {
            val parts = ArrayList<String>(2)
            if (decoration.contains(TextDecoration.Underline)) parts += "underline"
            if (decoration.contains(TextDecoration.LineThrough)) parts += "line-through"
            if (parts.isNotEmpty()) map["textDecoration"] = parts.joinToString(" ")
        }
    }

    /** A text size in points, with the user's font scale applied. [em] is what one em is worth. */
    private fun fontSize(
        size: TextUnit,
        fontScale: Float,
        em: Float,
    ): Float? =
        when {
            !size.isSpecified -> null
            size.isSp -> size.value * fontScale
            size.isEm -> size.value * em
            else -> null
        }

    /** Material's `Text(color = { ... })` keeps the color as a function, outside the text style. */
    private fun producedColor(modifiers: List<ModifierInfo>): Color? {
        for (info in modifiers) {
            val producer = reflection.get(info.modifier, "color") as? ColorProducer ?: continue
            return try {
                producer().takeIf { it.isSpecified }
            } catch (_: Throwable) {
                null
            }
        }
        return null
    }

    /**
     * The size Compose chose for a text that is sized to fit its box (`autoSize`), read from the
     * layout its node keeps. The layout that Compose hands out carries the style as the app wrote
     * it. Unspecified where it cannot be read; the text then keeps the size the app wrote.
     */
    private fun fittedSize(info: ModifierInfo): TextUnit {
        val node = reflection.get(info.coordinates, "layoutModifierNode") ?: return TextUnit.Unspecified
        // A text that can be selected is drawn by a node inside its own.
        val text = reflection.get(node, "delegate") ?: node
        val cache = reflection.get(text, "_layoutCache") ?: return TextUnit.Unspecified
        val layout = reflection.get(cache, "layoutCache") as? TextLayoutResult ?: return TextUnit.Unspecified
        return layout.layoutInput.style.fontSize
    }

    /** What the text's own node knows about how the text was drawn. */
    private class Drawn(
        /** The text is larger than its box. */
        val sticksOut: Boolean,
        /** The platform's own layout of the text. Null for a text of more than one paragraph. */
        val platform: Layout?,
        /** The area, in pixels, a brush is spread over: the size the text was laid out at. */
        val painted: Size,
    )

    /** Null where Compose's private fields cannot be read. The text is then recorded in full. */
    private fun drawn(modifiers: List<ModifierInfo>): Drawn? {
        for (info in modifiers) {
            val node = reflection.get(info.coordinates, "layoutModifierNode") ?: continue
            val cache = reflection.get(reflection.get(node, "delegate") ?: node, "_layoutCache") ?: continue
            // A plain text keeps its one paragraph. A text with styles keeps a layout result.
            val plain = reflection.get(cache, "paragraph")
            if (plain != null) {
                val paragraph = plain as? Paragraph ?: return null
                return Drawn(reflection.get(cache, "didOverflow") == true, platform(plain), Size(paragraph.width, paragraph.height))
            }
            val layout = reflection.get(cache, "layoutCache") as? TextLayoutResult ?: return null
            val paragraphs = reflection.get(layout.multiParagraph, "paragraphInfoList") as? List<*>
            val only = paragraphs?.singleOrNull()?.let { reflection.get(it, "paragraph") }
            val drawn = layout.multiParagraph
            return Drawn(
                layout.didOverflowWidth || layout.size.height < drawn.height,
                only?.let { platform(it) },
                Size(drawn.width, drawn.height),
            )
        }
        return null
    }

    private fun platform(paragraph: Any): Layout? = reflection.get(paragraph, "layout")?.let { reflection.get(it, "layout") } as? Layout

    /**
     * The text as the screen showed it: what the platform's own layout of the text holds, up to
     * the end of its last line. That is where an ellipsis is, at whichever end, and where a text
     * of more lines than it may have stops. Compose hands out neither, and makes an ellipsis at
     * the start or in the middle in two different ways, by Android version.
     */
    private fun shownText(
        platform: Layout?,
        maxLines: Int,
    ): String? {
        if (platform == null) return null
        return try {
            // Android can lay out a line more than the text may have.
            val lines = minOf(platform.lineCount, maxLines)
            if (lines <= 0) return null
            // Android puts a zero-width character where each letter behind an ellipsis was.
            platform.text
                .subSequence(0, platform.getLineEnd(lines - 1))
                .toString()
                .replace("\uFEFF", "")
        } catch (_: RuntimeException) {
            null
        }
    }

    /** Where each line after the first begins in a text that breaks only at newline characters. */
    private fun newlineBreaks(
        text: String,
        maxLines: Int,
    ): List<Int> {
        val breaks = ArrayList<Int>()
        var from = text.indexOf('\n')
        while (from >= 0 && from + 1 < text.length && breaks.size + 1 < maxLines) {
            breaks += from + 1
            from = text.indexOf('\n', from + 1)
        }
        return breaks
    }

    private fun round1(value: Float): Float = Math.round(value * 10f) / 10f

    /** Letter spacing is added at every letter, so it keeps two decimal places. */
    private fun round2(value: Float): Float = Math.round(value * 100f) / 100f

    private companion object {
        const val DEFAULT_FONT_SIZE = 14f
        const val BLUR_DEVIATION = 0.57735f
    }
}

/**
 * What the device left out of a text: the letters from [from] to [to] of the whole text,
 * with [inPlace] letters shown in their place, an ellipsis or nothing.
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
        /** Null when the shown text is the whole text. */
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

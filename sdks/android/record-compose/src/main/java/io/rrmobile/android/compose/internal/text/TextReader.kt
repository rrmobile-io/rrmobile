package io.rrmobile.android.compose.internal.text

import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.PlaceholderVerticalAlign
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.isSpecified
import io.rrmobile.android.compose.internal.round1
import io.rrmobile.android.compose.internal.round2
import io.rrmobile.android.compose.internal.style.BrushReader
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
    private val brushes: BrushReader,
    reflection: Reflection,
) {
    private val nodes = TextNodeReader(reflection)
    private val styles = TextStyleReader(brushes)
    private val spans = TextSpanReader(styles)
    private val results = ArrayList<TextLayoutResult>(1)
    private val kept = WeakHashMap<Any, KeptText>()

    /** The layout of a text field, as it was last laid out. */
    fun layoutOf(semantics: SemanticsConfiguration): TextLayoutResult? {
        results.clear()
        try {
            semantics.getOrNull(SemanticsActions.GetTextLayoutResult)?.action?.invoke(results)
        } catch (_: Throwable) {
        }
        return results.firstOrNull().also { results.clear() }
    }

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
                (known.fittedBy < 0 || nodes.fittedSize(modifiers[known.fittedBy]) == known.fittedSize)
            ) {
                // A color given as a function can change without anything else changing.
                if (known.colorIsProduced) styles.writeColor(nodes.producedColor(modifiers), target)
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
        val layout = layoutOf(semantics)
        if (layout == null) {
            if (withLayout) kept.remove(node)
            return
        }
        val input = layout.layoutInput
        val fontScale = node.density.fontScale
        val textStyle = input.style

        val colorIsProduced = !textStyle.color.isSpecified
        // A color in the text style is kept with the style. One given as a function is read at every reading.
        if (colorIsProduced) styles.writeColor(nodes.producedColor(modifiers), target) else styles.writeColor(textStyle.color, style)
        // The style says the size the app wrote. A text that is sized to fit was drawn at another.
        val fittedBy = nodes.fittedBy(modifiers)
        val fittedSize = if (fittedBy >= 0) nodes.fittedSize(modifiers[fittedBy]) else TextUnit.Unspecified
        val drawnSize = if (fittedSize.isSpecified) fittedSize else textStyle.fontSize
        val fontSize = styles.fontSize(drawnSize, fontScale, DEFAULT_FONT_SIZE * fontScale) ?: (DEFAULT_FONT_SIZE * fontScale)
        if (round1(fontSize) != DEFAULT_FONT_SIZE) style["fontSize"] = round1(fontSize)
        styles.writeFont(textStyle.fontWeight, textStyle.fontStyle, textStyle.fontFamily, textStyle.textDecoration, style)
        styles.writeAlign(textStyle, input.layoutDirection, style)
        var lineHeight = styles.fontSize(textStyle.lineHeight, fontScale, fontSize)
        if (withLayout && lineHeight != null && layout.lineCount == 1) {
            // Compose does not make the only line of a text lower than its letters, whatever line
            // height the style asks for. What is recorded is the line on the screen.
            val shown = (layout.getLineBottom(0) - layout.getLineTop(0)) / node.density.density
            if (shown > 0f && abs(shown - lineHeight) >= 0.5f) lineHeight = shown
        }
        lineHeight?.let { style["lineHeight"] = round1(it) }
        styles
            .fontSize(textStyle.letterSpacing, fontScale, fontSize)
            ?.let { round2(it) }
            ?.takeIf { it != 0f }
            ?.let { style["letterSpacing"] = it }
        styles.shadow(textStyle.shadow, node.density.density)?.let { style["textShadow"] = it }
        // What the screen drew is in the layout the text's node keeps. The layout Compose hands
        // out for a plain text is made again, at the widest the text could have been.
        val drawn = if (withLayout) nodes.drawn(modifiers) else null
        // Compose draws a text that does not fit its box inside the box, unless it is told not to.
        if (drawn != null && drawn.sticksOut && input.overflow == TextOverflow.Clip) style["clip"] = true
        // A text filled with a gradient. Compose spreads it over the area the text was laid out in.
        textStyle.brush?.takeIf { it !is SolidColor }?.let { brush ->
            val gradient =
                drawn?.let {
                    brushes.gradient(brush, textStyle.alpha.takeUnless { a -> a.isNaN() } ?: 1f, it.painted, node.coordinates.size)
                }
            if (gradient != null) {
                style["colorGradient"] = gradient
            } else {
                brushes.firstColor(brush, 1f)?.let { style["color"] = it }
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
                nodes
                    .shownText(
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

        spans.read(input.text, cut, objects, fontScale, fontSize, node.density.density)?.let { wireframe.spans = it }
        kept[node] =
            KeptText(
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

    private companion object {
        const val DEFAULT_FONT_SIZE = 14f
    }
}

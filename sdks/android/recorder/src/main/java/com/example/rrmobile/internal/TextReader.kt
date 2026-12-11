package com.example.rrmobile.internal

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorProducer
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.font.GenericFontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.isSpecified
import java.util.WeakHashMap

/**
 * Reads how a text looks: its style, where its lines break and which parts
 * are styled differently. Everything comes from the text's layout result,
 * which Compose hands out through a public semantics action. The one thing
 * read from a private field is a color given as a function.
 *
 * Asking for the layout result is slow: for a plain text Compose lays the whole text out again
 * on every call. So what was read from it is kept for each text, and used again while the text,
 * its modifiers and its size are the same. On a screen of cards that took a reading from about
 * 4 ms to under 1 ms (MeasureTest).
 */
internal class TextReader(private val styles: StyleReader, private val reflection: Reflection) {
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
        val lineBreaks: List<Int>?,
        val spans: List<Map<String, Any?>>?,
    ) {
        fun holdsFor(text: String?, modifiers: List<ModifierInfo>, node: LayoutInfo): Boolean {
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
            if (known != null && known.holdsFor(wireframe.text, modifiers, node)) {
                // A color given as a function can change without anything else changing.
                if (known.colorIsProduced) writeColor(producedColor(modifiers), target)
                target.putAll(known.style)
                wireframe.lineBreaks = known.lineBreaks
                wireframe.spans = known.spans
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
        if (colorIsProduced) writeColor(producedColor(modifiers), target) else writeColor(textStyle.color, target)
        val fontSize = fontSize(textStyle.fontSize, fontScale, DEFAULT_FONT_SIZE * fontScale) ?: (DEFAULT_FONT_SIZE * fontScale)
        if (round1(fontSize) != DEFAULT_FONT_SIZE) style["fontSize"] = round1(fontSize)
        writeFont(textStyle.fontWeight, textStyle.fontStyle, textStyle.fontFamily, textStyle.textDecoration, style)
        when (textStyle.textAlign) {
            TextAlign.Center -> style["textAlign"] = "center"
            TextAlign.Justify -> style["textAlign"] = "justify"
            TextAlign.Right -> style["textAlign"] = "right"
            TextAlign.Start -> if (input.layoutDirection == LayoutDirection.Rtl) style["textAlign"] = "right"
            TextAlign.End -> if (input.layoutDirection == LayoutDirection.Ltr) style["textAlign"] = "right"
            else -> if (textStyle.textAlign == TextAlign.Unspecified && input.layoutDirection == LayoutDirection.Rtl) style["textAlign"] = "right"
        }
        fontSize(textStyle.lineHeight, fontScale, fontSize)?.let { style["lineHeight"] = round1(it) }

        target.putAll(style)
        if (!withLayout) return
        if (layout.lineCount > 1) {
            wireframe.lineBreaks = (1 until layout.lineCount).map { layout.getLineStart(it) }
        }

        val text = input.text
        val spans = ArrayList<Pair<Int, MutableMap<String, Any?>>>()
        try {
            for (range in text.getLinkAnnotations(0, text.length)) {
                if (range.end <= range.start) continue
                val span = linkedMapOf<String, Any?>("start" to range.start, "end" to range.end)
                range.item.styles?.style?.let { spanStyle(it, fontScale, fontSize) }?.takeIf { it.isNotEmpty() }?.let { span["style"] = it }
                span["link"] = true
                spans += range.start to span
            }
        } catch (_: Throwable) {
        }
        val links = spans.size
        for (range in text.spanStyles) {
            val spanStyle = spanStyle(range.item, fontScale, fontSize)
            if (spanStyle.isEmpty() || range.end <= range.start) continue
            // Compose lays a link out with its style as an ordinary span over the same range.
            // That span and the link are one span here.
            val link = (0 until links).map { spans[it].second }.firstOrNull { it["start"] == range.start && it["end"] == range.end }
            if (link != null && (link["style"] == null || link["style"] == spanStyle)) {
                link.remove("link")
                link["style"] = spanStyle
                link["link"] = true
                continue
            }
            spans += range.start to linkedMapOf("start" to range.start, "end" to range.end, "style" to spanStyle)
        }
        if (spans.isNotEmpty()) wireframe.spans = spans.sortedBy { it.first }.map { it.second }
        kept[node] = Kept(
            wireframe.text,
            Array(modifiers.size) { modifiers[it].modifier },
            node.coordinates.size,
            node.density.density,
            fontScale,
            node.layoutDirection,
            style,
            colorIsProduced,
            wireframe.lineBreaks,
            wireframe.spans,
        )
    }

    private fun writeColor(color: Color?, style: MutableMap<String, Any?>) {
        color?.let { styles.hex(it, 1f) }?.takeIf { it != "#000000" }?.let { style["color"] = it }
    }

    private fun spanStyle(span: SpanStyle, fontScale: Float, baseFontSize: Float): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        if (span.color.isSpecified) styles.hex(span.color, 1f)?.let { map["color"] = it }
        fontSize(span.fontSize, fontScale, baseFontSize)?.let { map["fontSize"] = round1(it) }
        writeFont(span.fontWeight, span.fontStyle, span.fontFamily, span.textDecoration, map, defaults = false)
        if (span.background.isSpecified) styles.hex(span.background, 1f)?.let { map["backgroundColor"] = it }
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
    private fun fontSize(size: TextUnit, fontScale: Float, em: Float): Float? = when {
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

    private fun round1(value: Float): Float = Math.round(value * 10f) / 10f

    private companion object {
        const val DEFAULT_FONT_SIZE = 14f
    }
}

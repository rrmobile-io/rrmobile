package io.rrmobile.kmp.compose.internal.text

import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.GenericFontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.TextUnitType
import io.rrmobile.kmp.compose.internal.ComposeInternals
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.compose.internal.colorOf
import io.rrmobile.kmp.compose.internal.hex
import io.rrmobile.kmp.compose.internal.number

private const val DEFAULT_FONT_SIZE = 14f

/** Reads how the letters of a text look. */
internal class TextStyles(
    private val state: ReadState,
) {
    private val scale get() = state.scale
    private val tree get() = state.tree

    /** False once a Compose release without the laid out font size was met: it is then not asked again. */
    private var fittedReadable = true

    /** Writes the style of a text, and returns its font size in points. */
    fun textStyle(
        layout: TextLayoutResult,
        info: LayoutInfo,
        style: MutableMap<String, Any?>,
    ): Float {
        val input = layout.layoutInput
        val text = input.style
        val density = input.density
        if (text.color.isSpecified) {
            style["color"] = hex(text.color)
        } else {
            text.brush?.let { brush -> colorOf(brush, 1f)?.let { style["color"] = it } }
        }
        // The style says the size the app wrote. A text that is sized to fit its box was drawn at
        // another (specs/platforms/android.md, "Boxes of one view", rule 5).
        val drawnSize = laidOutFontSize(layout)?.takeIf { it.type == TextUnitType.Sp } ?: text.fontSize
        val fontSize = points(drawnSize, density, 0f)
        if (fontSize != null) style["fontSize"] = number(fontSize)
        text.fontWeight?.let { style["fontWeight"] = it.weight }
        if (text.fontStyle == FontStyle.Italic) style["fontStyle"] = "italic"
        (text.fontFamily as? GenericFontFamily)?.let { style["fontFamily"] = it.name }
        val rightToLeft = info.layoutDirection == LayoutDirection.Rtl
        when (text.textAlign) {
            TextAlign.Center -> style["textAlign"] = "center"
            TextAlign.Justify -> style["textAlign"] = "justify"
            TextAlign.Right -> style["textAlign"] = "right"
            TextAlign.Left -> if (rightToLeft) style["textAlign"] = "left"
            TextAlign.End -> if (!rightToLeft) style["textAlign"] = "right"
            else -> if (rightToLeft) style["textAlign"] = "right"
        }
        val lines = layout.lineCount
        if (lines > 0) {
            // The distance from one line to the next, as the screen shows it.
            val height = (layout.getLineBottom(lines - 1) - layout.getLineTop(0)) / lines
            if (height > 0f) style["lineHeight"] = number(height / scale)
        }
        points(text.letterSpacing, density, fontSize ?: 14f)?.let { if (it != 0f) style["letterSpacing"] = number(it) }
        decorationOf(text.textDecoration)?.let { style["textDecoration"] = it }
        shadowOf(text.shadow)?.let { style["textShadow"] = it }
        return fontSize ?: DEFAULT_FONT_SIZE
    }

    /** What a span says that the format records. A span says what differs, so each value it has is written. */
    fun spanStyle(
        span: SpanStyle,
        density: Density,
        baseFontSize: Float,
    ): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        if (span.color.isSpecified) {
            map["color"] = hex(span.color)
        } else {
            // A span filled with a gradient has the gradient's first color.
            span.brush?.let { brush -> colorOf(brush, span.alpha.takeUnless { it.isNaN() } ?: 1f)?.let { map["color"] = it } }
        }
        val fontSize = points(span.fontSize, density, baseFontSize)
        if (fontSize != null) map["fontSize"] = number(fontSize)
        // An em of letter spacing is an em of the span's own font size.
        points(span.letterSpacing, density, fontSize ?: baseFontSize)?.let { map["letterSpacing"] = number(it) }
        span.fontWeight?.let { map["fontWeight"] = it.weight }
        if (span.fontStyle == FontStyle.Italic) map["fontStyle"] = "italic"
        (span.fontFamily as? GenericFontFamily)?.let { map["fontFamily"] = it.name }
        decorationOf(span.textDecoration)?.let { map["textDecoration"] = it }
        if (span.background.isSpecified) map["backgroundColor"] = hex(span.background)
        shadowOf(span.shadow)?.let { map["textShadow"] = it }
        return map
    }

    /**
     * A shadow behind the letters, in points. `null` for none, and for one that cannot be seen.
     * Compose gives its offset and blur radius in pixels. Where Compose draws with Skia the blur
     * radius is the standard deviation of the blur, and the format's `blur` is twice the
     * standard deviation, as CSS has it.
     */
    private fun shadowOf(shadow: Shadow?): Map<String, Any?>? {
        if (shadow == null || shadow == Shadow.None) return null
        if (!shadow.color.isSpecified || shadow.color.alpha <= 0f) return null
        val map = linkedMapOf<String, Any?>("color" to hex(shadow.color))
        if (shadow.offset.isSpecified) {
            number(shadow.offset.x / scale).takeIf { it != 0.0 }?.let { map["offsetX"] = it }
            number(shadow.offset.y / scale).takeIf { it != 0.0 }?.let { map["offsetY"] = it }
        }
        map["blur"] = number(2f * maxOf(shadow.blurRadius, 0f) / scale)
        return map
    }

    /** The size a text was laid out at where that is not the size in its style, as for a text sized to fit its box (`autoSize`). */
    private fun laidOutFontSize(layout: TextLayoutResult): TextUnit? {
        if (!fittedReadable || tree.limited) return null
        return try {
            ComposeInternals.laidOutFontSize(layout)
        } catch (_: Throwable) {
            fittedReadable = false
            null
        }
    }
}

private fun decorationOf(decoration: TextDecoration?): String? {
    if (decoration == null) return null
    val parts = ArrayList<String>()
    if (TextDecoration.Underline in decoration) parts.add("underline")
    if (TextDecoration.LineThrough in decoration) parts.add("line-through")
    return parts.takeIf { it.isNotEmpty() }?.joinToString(" ")
}

/** A text size in points: `sp` times the user's font scale, `em` times the font size. */
private fun points(
    unit: TextUnit,
    density: Density,
    fontSize: Float,
): Float? =
    when (unit.type) {
        TextUnitType.Sp -> unit.value * density.fontScale
        TextUnitType.Em -> unit.value * fontSize
        else -> null
    }

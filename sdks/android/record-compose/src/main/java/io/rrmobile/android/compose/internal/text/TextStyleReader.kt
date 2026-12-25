package io.rrmobile.android.compose.internal.text

import androidx.compose.ui.geometry.isSpecified
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.isSpecified
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.font.GenericFontFamily
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.isSpecified
import io.rrmobile.android.compose.internal.round1
import io.rrmobile.android.compose.internal.round2
import io.rrmobile.android.compose.internal.style.BrushReader
import io.rrmobile.android.compose.internal.style.hex

/** Writes the style of a text, or of a part of one, as specs/format/wireframes.md has it. */
internal class TextStyleReader(
    private val brushes: BrushReader,
) {
    fun writeColor(
        color: Color?,
        style: MutableMap<String, Any?>,
    ) {
        color?.let { hex(it, 1f) }?.takeIf { it != "#000000" }?.let { style["color"] = it }
    }

    /** A text is on the left unless it says otherwise, so only another side is written. */
    fun writeAlign(
        textStyle: TextStyle,
        direction: LayoutDirection,
        style: MutableMap<String, Any?>,
    ) {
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
                if (direction == LayoutDirection.Rtl) style["textAlign"] = "right"
            }

            TextAlign.End -> {
                if (direction == LayoutDirection.Ltr) style["textAlign"] = "right"
            }

            else -> {
                if (textStyle.textAlign == TextAlign.Unspecified &&
                    direction == LayoutDirection.Rtl
                ) {
                    style["textAlign"] = "right"
                }
            }
        }
    }

    fun writeFont(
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

    fun spanStyle(
        span: SpanStyle,
        fontScale: Float,
        baseFontSize: Float,
        density: Float,
    ): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>()
        if (span.color.isSpecified) {
            hex(span.color, 1f)?.let { map["color"] = it }
        } else {
            // A span filled with a gradient has the gradient's first color.
            span.brush?.let { brush -> brushes.firstColor(brush, span.alpha.takeUnless { it.isNaN() } ?: 1f)?.let { map["color"] = it } }
        }
        val spanFontSize = fontSize(span.fontSize, fontScale, baseFontSize)
        spanFontSize?.let { map["fontSize"] = round1(it) }
        // An em of letter spacing is an em of the span's own font size.
        fontSize(span.letterSpacing, fontScale, spanFontSize ?: baseFontSize)?.let { map["letterSpacing"] = round2(it) }
        writeFont(span.fontWeight, span.fontStyle, span.fontFamily, span.textDecoration, map, defaults = false)
        if (span.background.isSpecified) hex(span.background, 1f)?.let { map["backgroundColor"] = it }
        shadow(span.shadow, density)?.let { map["textShadow"] = it }
        return map
    }

    /** A shadow behind the letters, in points. Null for none, and for one that cannot be seen. */
    fun shadow(
        shadow: Shadow?,
        density: Float,
    ): Map<String, Any?>? {
        if (shadow == null || shadow == Shadow.None || !shadow.color.isSpecified) return null
        val color = hex(shadow.color, 1f) ?: return null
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

    /** A text size in points, with the user's font scale applied. [em] is what one em is worth. */
    fun fontSize(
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

    private companion object {
        const val BLUR_DEVIATION = 0.57735f
    }
}

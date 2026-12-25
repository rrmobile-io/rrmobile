package io.rrmobile.android.internal.text

import android.graphics.Color
import android.os.Build
import android.text.Spanned
import android.text.TextPaint
import android.text.style.CharacterStyle
import android.text.style.ClickableSpan
import io.rrmobile.android.internal.PaintGradients
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.react.ReactTextLines
import io.rrmobile.android.internal.toPoints

/** Reads the parts of a text that look different from the rest (feature spec 007, rule 17). Main thread only. */
internal class TextSpanReader(
    private val density: Float,
    private val letters: LetterStyle,
) {
    private val base = TextPaint()
    private val work = TextPaint()

    /**
     * The parts of the text that look different from the rest (rule 17). The text is cut where
     * its character styles change. Each piece is drawn the way Android draws it: every style of
     * the piece changes a copy of the view's paint, and the span says how the copy differs.
     */
    fun spans(
        paint: TextPaint,
        color: Int,
        text: Spanned,
        end: Int,
        offsets: TextOffsets,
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
        val weight = letters.weight(work)
        if (weight != letters.weight(base)) map["fontWeight"] = weight
        if (letters.italic(work) && !letters.italic(base)) map["fontStyle"] = "italic"
        val family = SystemTypefaces.family(work.typeface)
        if (family != null && family != (SystemTypefaces.family(base.typeface) ?: "sans-serif")) map["fontFamily"] = family
        val spacing = letters.spacing(work.letterSpacing, work.textSize)
        if (spacing != letters.spacing(base.letterSpacing, base.textSize)) map["letterSpacing"] = spacing
        val underline = work.isUnderlineText || lines?.underline == true
        val strike = work.isStrikeThruText || lines?.strike == true
        if (underline != base.isUnderlineText ||
            strike != base.isStrikeThruText
        ) {
            letters.decoration(underline, strike)?.let { map["textDecoration"] = it }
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
                map["textShadow"] = letters.shadow(radius, work.shadowLayerDx, work.shadowLayerDy, shadowColor)
            }
        }
        val variant = letters.variant(work)
        if (variant != null && variant != letters.variant(base)) map["fontVariant"] = variant
        return map.takeIf { it.isNotEmpty() }
    }

    /** Pixels to points, rounded to one decimal place. */
    private fun points(pixels: Float): Float = toPoints(pixels, density)
}

package io.rrmobile.android.internal.text

import android.os.Build
import android.text.Layout
import android.widget.TextView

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

package io.rrmobile.android.internal.text

import android.text.Layout

/**
 * The text a `PreparedLayoutTextView` draws: the [layout] it draws, [verticalOffset] pixels
 * below its padding (feature spec 010, rule 7), and the whole text its `getText()` returns.
 */
internal class PreparedText(
    val layout: Layout,
    val verticalOffset: Float,
    /** The most lines the text may have, or 0 for any number. */
    val maxLines: Int,
    /** True when the text is justified. */
    val justified: Boolean,
    val whole: CharSequence?,
    /** True when the view's overflow cuts the text off at its padding. */
    val clips: Boolean,
)

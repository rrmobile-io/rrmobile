package io.rrmobile.android.compose.internal.text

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

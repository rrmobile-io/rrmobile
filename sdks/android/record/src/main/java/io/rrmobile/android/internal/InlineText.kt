package io.rrmobile.android.internal

/**
 * A place in a text that the toolkit leaves for another view, such as an icon in a sentence, as the
 * tree walk found it: [offset] is the place's character in the recorded text, and the box is in
 * points, relative to the text's box. Main thread only; it never reaches an event as it is.
 */
@RRMobileInternalApi
public class InlineSlot(
    public val offset: Int,
    public val x: Float,
    public val y: Float,
    public val width: Float,
    public val height: Float,
    public val verticalAlign: String?,
)

/** An inline box as it goes into an event: a slot and the wireframes the toolkit placed in it. */
@RRMobileInternalApi
public class InlineBox(
    public val offset: Int,
    public val width: Float,
    public val height: Float,
    public val verticalAlign: String?,
    public val children: List<Wireframe>,
)

/**
 * Puts one U+FFFC character in place of each of [ranges], the text a toolkit keeps for an inline
 * view and does not show, and moves offsets into the text to match. The ranges are in order and do
 * not overlap.
 */
@RRMobileInternalApi
public class InlineText(
    private val ranges: List<Pair<Int, Int>>,
) {
    public fun text(text: String): String {
        val out = StringBuilder(text.length)
        var at = 0
        for ((start, end) in ranges) {
            out.append(text, at, start).append(OBJECT)
            at = end
        }
        return out.append(text, at, text.length).toString()
    }

    /** Where an offset that starts something lands. One inside a range lands on its character. */
    public fun start(offset: Int): Int = move(offset, inside = 0)

    /** Where an offset that ends something lands. One inside a range lands just after its character. */
    public fun end(offset: Int): Int = move(offset, inside = 1)

    private fun move(
        offset: Int,
        inside: Int,
    ): Int {
        var removed = 0
        for ((start, end) in ranges) {
            if (offset <= start) break
            if (offset < end) return start - removed + inside
            removed += end - start - 1
        }
        return offset - removed
    }

    @RRMobileInternalApi
    public companion object {
        public const val OBJECT: Char = '\uFFFC'
    }
}

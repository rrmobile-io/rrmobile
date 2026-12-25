package io.rrmobile.android.internal

/**
 * What drawing code drew on a [RecordingCanvas]: [behind] before the view's content, [over] after
 * it, each a drawing (specs/format/wireframes.md#drawings). [leftOut] is true when it drew
 * something that is not recorded, such as a bitmap or a text, or more path data than a drawing
 * may hold.
 */
@RRMobileInternalApi
public class Drawn(
    public val behind: Map<String, Any?>?,
    public val over: Map<String, Any?>?,
    public val leftOut: Boolean,
    public val reach: Reach? = null,
    public val pathReach: Reach? = null,
)

/**
 * How far what was drawn reaches, in points of the drawing's own space, an outline's width
 * included: past the drawing's box when it reaches outside it, as React Native's `outline` does.
 * Only shapes that are neither clipped nor turned or scaled count. [Drawn.pathReach] is the same
 * without the outlines' width.
 */
@RRMobileInternalApi
public data class Reach(
    val left: Float,
    val top: Float,
    val right: Float,
    val bottom: Float,
) {
    public fun union(other: Reach): Reach =
        Reach(minOf(left, other.left), minOf(top, other.top), maxOf(right, other.right), maxOf(bottom, other.bottom))
}

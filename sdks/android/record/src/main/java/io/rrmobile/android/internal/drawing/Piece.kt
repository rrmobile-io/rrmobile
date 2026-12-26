package io.rrmobile.android.internal.drawing

/**
 * One thing a drawable draws, in the place it draws it: a rectangle in pixels of the space the
 * drawable's bounds are in, which for a background is the view's own. It is exactly one of a
 * plain box with [style], a drawing with [vector], and a [picture].
 */
internal class Piece(
    val left: Float,
    val top: Float,
    val right: Float,
    val bottom: Float,
) {
    /** The style of a plain box (feature spec 007, rule 11). */
    var style: MutableMap<String, Any?>? = null

    /** A drawing made in code (rule 12). */
    var vector: Map<String, Any?>? = null

    /** A picture, whose pixels are never read (rule 14), unless it is a small vector drawable in one color. */
    var picture = false

    /** The PNG `data:` URL of a picture that is a small vector drawable in one color (feature spec 005, rule 11). */
    var src: String? = null

    val width get() = right - left
    val height get() = bottom - top

    /** The same piece, [dx] and [dy] pixels further right and down. */
    fun moved(
        dx: Float,
        dy: Float,
    ): Piece {
        if (dx == 0f && dy == 0f) return this
        val piece = Piece(left + dx, top + dy, right + dx, bottom + dy)
        piece.style = style
        piece.vector = vector
        piece.picture = picture
        piece.src = src
        return piece
    }
}

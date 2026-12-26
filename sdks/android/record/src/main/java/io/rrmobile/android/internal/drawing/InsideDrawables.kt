package io.rrmobile.android.internal.drawing

import android.graphics.drawable.Drawable

/** A drawable that another one draws in its drawing code, with the top left corner of its bounds at [left], [top] of the other's space. */
internal class Inside(
    val drawable: Drawable,
    val left: Float,
    val top: Float,
)

/**
 * Says which drawables [of]'s drawable draws inside itself, in its own drawing code, where the
 * recorder's canvas cannot see them: Android draws a vector drawable without asking the canvas.
 */
internal fun interface InsideDrawables {
    fun of(
        drawable: Drawable,
        out: MutableList<Inside>,
    )
}

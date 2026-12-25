package io.rrmobile.android.internal

import android.text.TextPaint

/**
 * One run of letters as the canvas was asked to draw it, for the two texts that Material draws
 * in code (feature spec 007, rule 30). [left] and [baseline] are in pixels of the drawing's own
 * space, after the transform in force, and [scale] is how much larger that transform draws the
 * letters than [paint], a copy of the paint they were drawn with, says.
 */
@RRMobileInternalApi
public class DrawnText(
    public val text: String,
    public val left: Float,
    public val baseline: Float,
    public val scale: Float,
    public val paint: TextPaint,
    public val color: Int,
)

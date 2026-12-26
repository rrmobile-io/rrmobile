package io.rrmobile.android.internal

import android.graphics.RectF
import io.rrmobile.android.internal.views.fills

/**
 * One shape as the canvas was asked to draw it, kept beside its path data so that a reader can
 * tell a plain box (feature spec 007, rule 11). [bounds] are in pixels of the drawing's own
 * space, after the transform in force.
 */
@RRMobileInternalApi
public class DrawnShape(
    public val kind: Int,
    public val bounds: RectF,
    /** The corner radius of a rounded rectangle, in pixels. */
    public val radius: Float,
    public val fills: Boolean,
    public val strokes: Boolean,
    /**
     * The color it was drawn in, with its transparency. For a shape with a shader, the first
     * color of its [gradient], and not set when the gradient cannot be read.
     */
    public val color: Int,
    /** The width of its outline, in pixels. */
    public val strokeWidth: Float,
    /** A clip was in force. */
    public val clipped: Boolean,
    /** Filled by a shader. Unless the canvas could read its [gradient], the shape itself was left out. */
    public val shader: Boolean,
    /** The gradient of the shader, in the drawing's own space, with the shape's transparency. */
    public val gradient: PaintGradient? = null,
) {
    @RRMobileInternalApi
    public companion object {
        public const val RECT: Int = 0
        public const val ROUND_RECT: Int = 1
        public const val OVAL: Int = 2

        /** A path the canvas could not tell the shape of. Its bounds are the path's. */
        public const val PATH: Int = 3

        /** A line, an arc, or a box that the transform in force turned or skewed. */
        public const val OTHER: Int = 4
    }
}

package io.rrmobile.kmp.compose.internal.drawing

import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import io.rrmobile.kmp.compose.internal.ComposeInternals

/**
 * Runs a node's drawing code into a canvas that draws nothing, and keeps what it filled
 * (feature spec 013, rule 12). No pixel is made or read.
 */
internal object DrawRecorder {
    /**
     * The rectangles, rounded rectangles, circles and straight lines the node drew, where nothing
     * turned or cut them. `null` when the drawing code failed, as code that draws text into the platform's own
     * canvas does.
     */
    fun shapes(
        node: DrawModifierNode,
        size: Size,
        density: Density,
        direction: LayoutDirection,
        anyShapeIsItsBox: Boolean = false,
    ): List<FilledShape>? {
        val canvas = SinkCanvas()
        val out = ArrayList<FilledShape>()
        return try {
            CanvasDrawScope().draw(density, direction, canvas, size) {
                val scope = ShapeScope(this, canvas, out, anyShapeIsItsBox)
                with(node) { scope.draw() }
            }
            out
        } catch (_: Throwable) {
            null
        }
    }

    /**
     * What [node] draws in a box of [size] pixels, as drawings in points (feature spec 013, rule
     * 12; specs/platforms/android.md, "Images and placeholders", rules 4 and 5). The drawing code
     * runs into a canvas that writes down each call and draws nothing. `null` for a box with no size.
     *
     * Drawing code that takes the platform's own canvas, as code that draws a text does, cannot
     * run here: it stops at that call. What it drew before is kept, and the result says that
     * something was left out.
     */
    fun drawing(
        node: DrawModifierNode,
        size: Size,
        density: Density,
        direction: LayoutDirection,
    ): Drawn? {
        if (!(size.width > 0f && size.height > 0f) || !(density.density > 0f)) return null
        val canvas = DrawingCanvas(1f / density.density)
        try {
            CanvasDrawScope().draw(density, direction, canvas, size) {
                val scope = DrawingScope(this, canvas)
                with(node) { scope.draw() }
            }
        } catch (_: Throwable) {
            canvas.leftOut = true
        }
        return canvas.result(size)
    }

    /**
     * The paths a vector picture draws, as the format's groups and paths, in the picture's own
     * space. `null` when the picture cannot be read or is larger than the format allows.
     */
    fun paths(
        vector: ComposeInternals.Vector,
        density: Density,
        direction: LayoutDirection,
    ): List<Map<String, Any?>>? {
        val canvas = SinkCanvas()
        val out = ArrayList<Map<String, Any?>>()
        val budget = IntArray(1) { MAX_PATH_DATA }
        return try {
            CanvasDrawScope().draw(density, direction, canvas, Size(vector.width, vector.height)) {
                ComposeInternals.drawVector(vector, PathScope(this, canvas, out, budget))
            }
            if (budget[0] < 0) null else out
        } catch (_: Throwable) {
            null
        }
    }
}

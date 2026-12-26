package io.rrmobile.android.compose.internal.drawing

import androidx.compose.ui.draw.BuildDrawCacheParams
import androidx.compose.ui.draw.CacheDrawScope
import androidx.compose.ui.draw.DrawResult
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.PathSegment
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.asComposePath
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.drawscope.ContentDrawScope
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.DrawStyle
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.LayoutDirection
import io.rrmobile.android.internal.Drawn
import io.rrmobile.android.internal.PathSegments
import io.rrmobile.android.internal.PathWriter
import io.rrmobile.android.internal.RecordingCanvas
import io.rrmobile.android.internal.Reflection

/**
 * Reads what a drawing modifier draws in code, as specs/features/003-drawings-made-in-code.md
 * describes. The modifier's drawing code runs on a canvas of our own ([RecordingCanvas]) that writes
 * down each shape instead of drawing it, and the shapes come back as drawings
 * (specs/format/wireframes.md#drawings), in points. Nothing is drawn on the screen. Main thread only.
 */
internal class DrawingReader(
    private val reflection: Reflection,
    longest: Int,
) {
    /** True for a modifier whose drawing code this reader runs. */
    fun isDrawing(modifier: Any): Boolean =
        when (modifier.javaClass.name) {
            DRAW_BEHIND, DRAW_WITH_CONTENT, DRAW_WITH_CACHE -> true
            else -> false
        }

    /**
     * The drawing node of a library's own that [node], the node of [modifier], draws with: the node
     * itself, or a node it hands its drawing to, as Material's wavy progress indicators do. Null
     * when it draws nothing, or when the recorder reads the modifier in another way.
     */
    fun libraryDrawing(
        modifier: Any,
        node: Any?,
    ): Any? {
        if (node == null || isDrawing(modifier) || modifier.javaClass.name in READ_ELSEWHERE) return null
        return drawingNode(node, 0)
    }

    private fun drawingNode(
        node: Any,
        depth: Int,
    ): Any? {
        if (node is DrawModifierNode) return node
        if (depth > 4) return null
        // A delegating node keeps its first delegate, and each delegate the next one as its child.
        var delegate = reflection.get(node, "delegate")
        while (delegate != null) {
            drawingNode(delegate, depth + 1)?.let { return it }
            delegate = reflection.get(delegate, "child")
        }
        return null
    }

    /**
     * What [modifier] draws in a box of [size] pixels: a drawing modifier, or a drawing node from
     * [libraryDrawing]. Null when its drawing code failed. [Drawn.leftOut] is true when it drew
     * something that is not recorded, such as a bitmap or a text, or more path data than a drawing
     * may hold.
     */
    @Suppress("UNCHECKED_CAST")
    fun read(
        modifier: Any,
        size: IntSize,
        density: Density,
        direction: LayoutDirection,
    ): Drawn? {
        if (size.width <= 0 || size.height <= 0) return null
        val area = Size(size.width.toFloat(), size.height.toFloat())
        catcher.reset(density.density, size.width, size.height)
        try {
            val code: (ContentDrawScope) -> Unit =
                when (modifier.javaClass.name) {
                    DRAW_BEHIND -> {
                        reflection.get(modifier, "onDraw") as? (DrawScope) -> Unit ?: return null
                    }

                    DRAW_WITH_CONTENT -> {
                        reflection.get(modifier, "onDraw") as? (ContentDrawScope) -> Unit ?: return null
                    }

                    DRAW_WITH_CACHE -> {
                        val build = reflection.get(modifier, "onBuildDrawCache") as? (CacheDrawScope) -> DrawResult ?: return null
                        cached(build, Params(area, density, direction)) ?: return null
                    }

                    // A cache node is built again, as `drawWithCache` is, so that its own cache stays as it is.
                    CACHE_NODE -> {
                        val build = reflection.get(modifier, "block") as? (CacheDrawScope) -> DrawResult ?: return null
                        cached(build, Params(area, density, direction)) ?: return null
                    }

                    else -> {
                        val node = modifier as? DrawModifierNode ?: return null
                        { scope -> with(node) { scope.draw() } }
                    }
                }
            scope.draw(density, direction, canvas, area) { code(Scope(this, catcher, reflection)) }
        } catch (_: Throwable) {
            return null
        }
        return catcher.result()
    }

    /**
     * The drawing code a `drawWithCache` modifier settles on: its build block, run again on a cache
     * scope of our own. That scope cannot make graphics layers, so a build block that asks for one
     * throws, and the drawing is left out.
     */
    @Suppress("UNCHECKED_CAST")
    private fun cached(
        build: (CacheDrawScope) -> DrawResult,
        params: BuildDrawCacheParams,
    ): ((ContentDrawScope) -> Unit)? {
        val type = CacheDrawScope::class.java
        val scope = type.getDeclaredConstructor().apply { isAccessible = true }.newInstance()
        type.getDeclaredField("cacheParams").apply { isAccessible = true }.set(scope, params)
        return reflection.get(build(scope), "block") as? (ContentDrawScope) -> Unit
    }

    // One of each, used again for every drawing: making an Android canvas allocates native memory.
    private val catcher = RecordingCanvas(ComposePaths, longest)
    private val canvas =
        androidx.compose.ui.graphics
            .Canvas(catcher)
    private val scope = CanvasDrawScope()

    private class Params(
        override val size: Size,
        override val density: Density,
        override val layoutDirection: LayoutDirection,
    ) : BuildDrawCacheParams

    /**
     * The scope the drawing code runs on. It passes every call to Compose's own scope, which draws
     * on the [Catcher], except two: a gradient becomes its first color, which the canvas could not
     * read back, and `drawContent` marks where the view's content would be.
     */
    private class Scope(
        private val inner: DrawScope,
        private val catcher: RecordingCanvas,
        private val reflection: Reflection,
    ) : ContentDrawScope,
        DrawScope by inner {
        override fun drawContent() = catcher.content()

        /** A brush as one color: its own, or a gradient's first. */
        private fun colorOf(brush: Brush): Color {
            if (brush is SolidColor) return brush.value
            @Suppress("UNCHECKED_CAST")
            val first = (reflection.get(brush, "colors") as? List<Color>)?.firstOrNull()
            if (first == null) catcher.leaveOut()
            return first ?: Color.Transparent
        }

        override fun drawLine(
            brush: Brush,
            start: Offset,
            end: Offset,
            strokeWidth: Float,
            cap: StrokeCap,
            pathEffect: PathEffect?,
            alpha: Float,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = inner.drawLine(colorOf(brush), start, end, strokeWidth, cap, pathEffect, alpha, colorFilter, blendMode)

        override fun drawRect(
            brush: Brush,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = inner.drawRect(colorOf(brush), topLeft, size, alpha, style, colorFilter, blendMode)

        override fun drawRoundRect(
            brush: Brush,
            topLeft: Offset,
            size: Size,
            cornerRadius: CornerRadius,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = inner.drawRoundRect(colorOf(brush), topLeft, size, cornerRadius, style, alpha, colorFilter, blendMode)

        override fun drawCircle(
            brush: Brush,
            radius: Float,
            center: Offset,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = inner.drawCircle(colorOf(brush), radius, center, alpha, style, colorFilter, blendMode)

        override fun drawOval(
            brush: Brush,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = inner.drawOval(colorOf(brush), topLeft, size, alpha, style, colorFilter, blendMode)

        override fun drawArc(
            brush: Brush,
            startAngle: Float,
            sweepAngle: Float,
            useCenter: Boolean,
            topLeft: Offset,
            size: Size,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = inner.drawArc(colorOf(brush), startAngle, sweepAngle, useCenter, topLeft, size, alpha, style, colorFilter, blendMode)

        override fun drawPath(
            path: Path,
            brush: Brush,
            alpha: Float,
            style: DrawStyle,
            colorFilter: ColorFilter?,
            blendMode: BlendMode,
        ) = inner.drawPath(path, colorOf(brush), alpha, style, colorFilter, blendMode)
    }

    private companion object {
        const val DRAW_BEHIND = "androidx.compose.ui.draw.DrawBehindElement"
        const val DRAW_WITH_CACHE = "androidx.compose.ui.draw.DrawWithCacheElement"
        const val DRAW_WITH_CONTENT = "androidx.compose.ui.draw.DrawWithContentElement"
        const val CACHE_NODE = "androidx.compose.ui.draw.CacheDrawModifierNodeImpl"

        /** Modifiers whose drawing the recorder reads in another way: as style, a picture or a text. */
        val READ_ELSEWHERE =
            setOf(
                "androidx.compose.foundation.BackgroundElement",
                "androidx.compose.foundation.BorderModifierNodeElement",
                "androidx.compose.ui.draw.PainterElement",
                "androidx.compose.foundation.text.modifiers.TextStringSimpleElement",
                "androidx.compose.foundation.text.modifiers.TextAnnotatedStringElement",
                "androidx.compose.foundation.text.modifiers.SelectableTextAnnotatedStringElement",
            )
    }

    /** Reads a path's own lines and curves with Compose's path iterator, on every Android version. */
    private object ComposePaths : PathSegments {
        override fun write(
            path: android.graphics.Path,
            writer: PathWriter,
        ): Boolean {
            for (segment in path.asComposePath()) {
                val p = segment.points
                when (segment.type) {
                    PathSegment.Type.Move -> {
                        writer.move(p[0], p[1])
                    }

                    PathSegment.Type.Line -> {
                        writer.line(p[2], p[3])
                    }

                    PathSegment.Type.Quadratic -> {
                        writer.quad(p[2], p[3], p[4], p[5])
                    }

                    PathSegment.Type.Cubic -> {
                        writer.cubic(p[2], p[3], p[4], p[5], p[6], p[7])
                    }

                    PathSegment.Type.Close -> {
                        writer.close()
                    }

                    else -> {}
                }
            }
            return true
        }
    }
}

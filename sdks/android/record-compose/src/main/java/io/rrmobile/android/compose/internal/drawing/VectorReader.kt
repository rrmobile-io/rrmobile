package io.rrmobile.android.compose.internal.drawing

import androidx.compose.runtime.State
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.BlendModeColorFilter
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.PathNode
import androidx.compose.ui.graphics.vector.VectorPainter
import androidx.compose.ui.unit.LayoutDirection
import io.rrmobile.android.compose.internal.round2
import io.rrmobile.android.compose.internal.round3
import io.rrmobile.android.compose.internal.style.BrushReader
import io.rrmobile.android.compose.internal.style.hex
import io.rrmobile.android.internal.PathData
import io.rrmobile.android.internal.Reflection
import java.util.WeakHashMap

/**
 * Reads a vector drawing as specs/format/wireframes.md describes it: the groups and paths that a
 * [VectorPainter] draws. `Icon` and `Image` with an `ImageVector`, and vector drawables loaded with
 * `painterResource` or `rememberAnimatedVectorPainter`, all draw with one.
 *
 * Compose keeps the drawing in private fields: the painter holds a component with the drawing's
 * own size and its root group, and every group holds its children, which are groups and paths.
 * They are read by field name, which the SDK's keep rules keep in a shrunk app. A drawing that
 * cannot be read is left out, and the image stays an empty box. Main thread only.
 */
internal class VectorReader(
    private val brushes: BrushReader,
    private val reflection: Reflection,
    /** The option `maxDrawingLength`: a drawing with more path data than this is left out. */
    private val longest: Int,
) {
    /** The path data last written for each path, and the commands it was written from. */
    private val written = WeakHashMap<Any, Pair<List<PathNode>, String>>()

    /** The drawing that [paint], a `Modifier.paint` element, draws. Null when it is not a vector drawing. */
    fun read(
        paint: Any,
        direction: LayoutDirection,
    ): Map<String, Any?>? =
        try {
            drawing(paint, direction)
        } catch (_: Throwable) {
            null
        }

    private fun drawing(
        paint: Any,
        direction: LayoutDirection,
    ): Map<String, Any?>? {
        val painter = reflection.get(paint, "painter") as? VectorPainter ?: return null
        val component = reflection.get(painter, "vector") ?: return null
        val root = reflection.get(component, "root") ?: return null
        val size = state(component, "viewportSize") as? Size ?: return null
        if (size.width <= 0f || size.height <= 0f) return null

        val budget = intArrayOf(longest)
        var children = group(root, budget) ?: return null
        // Compose mirrors a drawing that asks for it in a right-to-left layout.
        if (state(painter, "autoMirror") == true && direction == LayoutDirection.Rtl) {
            children =
                listOf(
                    linkedMapOf("type" to "group", "transform" to listOf(-1f, 0f, 0f, 1f, round2(size.width), 0f), "children" to children),
                )
        }
        val drawing = linkedMapOf<String, Any?>("width" to round2(size.width), "height" to round2(size.height))
        // The paint modifier's color filter, which Material's Icon sets from its tint, takes the place
        // of the drawing's own.
        val filter = reflection.get(paint, "colorFilter") ?: state(component, "intrinsicColorFilter")
        if (filter is BlendModeColorFilter &&
            filter.blendMode == BlendMode.SrcIn
        ) {
            hex(filter.color, 1f, keepTransparent = true)?.let { drawing["tint"] = it }
        }
        drawing["children"] = children
        return drawing
    }

    /**
     * What a group holds, or the root group itself when it moves or cuts what it holds. Null when
     * the drawing is larger than [budget] allows.
     */
    private fun group(
        group: Any,
        budget: IntArray,
    ): List<Map<String, Any?>>? {
        val nodes = reflection.get(group, "children") as? List<*> ?: return emptyList()
        val children = ArrayList<Map<String, Any?>>(nodes.size)
        for (node in nodes) {
            if (node == null) continue
            if (reflection.get(node, "pathData") != null) {
                path(node, budget)?.let(children::add)
            } else {
                val inner = group(node, budget) ?: return null
                children.addAll(inner)
            }
            if (budget[0] < 0) return null
        }
        val transform =
            matrix(
                number(group, "rotation", 0f),
                number(group, "pivotX", 0f),
                number(group, "pivotY", 0f),
                number(group, "scaleX", 1f),
                number(group, "scaleY", 1f),
                number(group, "translationX", 0f),
                number(group, "translationY", 0f),
            )

        @Suppress("UNCHECKED_CAST")
        val clip = (reflection.get(group, "clipPathData") as? List<PathNode>)?.takeIf { it.isNotEmpty() }?.let { write(group, it, budget) }
        if (budget[0] < 0) return null
        if (transform == null && clip == null) return children
        val map = linkedMapOf<String, Any?>("type" to "group")
        transform?.let { map["transform"] = it }
        clip?.let { map["clip"] = it }
        map["children"] = children
        return listOf(map)
    }

    private fun path(
        path: Any,
        budget: IntArray,
    ): Map<String, Any?>? {
        @Suppress("UNCHECKED_CAST")
        val commands = reflection.get(path, "pathData") as? List<PathNode> ?: return null
        if (commands.isEmpty()) return null
        val d = write(path, commands, budget)
        val map = linkedMapOf<String, Any?>("type" to "path", "d" to d)
        color(reflection.get(path, "fill") as? Brush, number(path, "fillAlpha", 1f))?.let { map["fill"] = it }
        if (reflection.get(path, "pathFillType") == EVEN_ODD) map["fillRule"] = "evenodd"
        val width = number(path, "strokeLineWidth", 0f)
        val stroke = if (width > 0f) color(reflection.get(path, "stroke") as? Brush, number(path, "strokeAlpha", 1f)) else null
        if (stroke != null) {
            map["stroke"] = stroke
            outline(path, width, map)
        }
        if (map["fill"] == null && stroke == null) return null
        val start = number(path, "trimPathStart", 0f)
        val end = number(path, "trimPathEnd", 1f)
        val offset = number(path, "trimPathOffset", 0f)
        if (start != 0f || end != 1f || offset != 0f) map["trim"] = listOf(round3(start), round3(end), round3(offset))
        return map
    }

    /** How the outline of [path] is drawn, but for its color. */
    private fun outline(
        path: Any,
        width: Float,
        map: MutableMap<String, Any?>,
    ) {
        round2(width).takeIf { it != 1f }?.let { map["strokeWidth"] = it }
        when (reflection.get(path, "strokeLineCap")) {
            CAP_ROUND -> map["lineCap"] = "round"
            CAP_SQUARE -> map["lineCap"] = "square"
        }
        when (reflection.get(path, "strokeLineJoin")) {
            JOIN_ROUND -> map["lineJoin"] = "round"
            JOIN_BEVEL -> map["lineJoin"] = "bevel"
        }
        round2(number(path, "strokeLineMiter", 4f)).takeIf { it != 4f }?.let { map["miterLimit"] = it }
    }

    /** A path's commands as SVG path data, written again only when the commands change. */
    private fun write(
        owner: Any,
        commands: List<PathNode>,
        budget: IntArray,
    ): String {
        val known = written[owner]
        val d = if (known != null && known.first === commands) known.second else pathData(commands).also { written[owner] = commands to it }
        budget[0] -= d.length
        return d
    }

    /** A solid color, or the first color of a gradient, with [alpha] applied. */
    private fun color(
        brush: Brush?,
        alpha: Float,
    ): String? =
        when (brush) {
            null -> null
            is SolidColor -> hex(brush.value, alpha)
            else -> brushes.firstColor(brush, alpha)
        }

    private fun number(
        target: Any,
        name: String,
        default: Float,
    ): Float = (reflection.get(target, name) as? Float)?.takeUnless { it.isNaN() } ?: default

    /** The value of a property that Compose keeps in a state object (`by mutableStateOf`). */
    private fun state(
        target: Any,
        name: String,
    ): Any? = (reflection.get(target, "$name\$delegate") as? State<*>)?.value

    companion object {
        private const val EVEN_ODD = 1
        private const val CAP_ROUND = 1
        private const val CAP_SQUARE = 2
        private const val JOIN_ROUND = 1
        private const val JOIN_BEVEL = 2

        /**
         * A group's transform as `[a, b, c, d, e, f]`, or null when it changes nothing. Compose
         * builds it as T(translation + pivot) · R(rotation) · S(scale) · T(−pivot).
         */
        fun matrix(
            rotation: Float,
            pivotX: Float,
            pivotY: Float,
            scaleX: Float,
            scaleY: Float,
            translationX: Float,
            translationY: Float,
        ): List<Float>? {
            val sameSize = scaleX == 1f && scaleY == 1f
            val samePlace = translationX == 0f && translationY == 0f
            if (rotation == 0f && sameSize && samePlace) return null
            val radians = Math.toRadians(rotation.toDouble())
            val cos = Math.cos(radians).toFloat()
            val sin = Math.sin(radians).toFloat()
            val a = cos * scaleX
            val b = sin * scaleX
            val c = -sin * scaleY
            val d = cos * scaleY
            val e = translationX + pivotX - (a * pivotX + c * pivotY)
            val f = translationY + pivotY - (b * pivotX + d * pivotY)
            return listOf(round4(a), round4(b), round4(c), round4(d), round2(e), round2(f))
        }

        /** Commands as SVG path data, with numbers rounded to two decimal places. */
        fun pathData(commands: List<PathNode>): String {
            val out = StringBuilder(commands.size * 12)

            fun command(
                letter: Char,
                vararg numbers: Float,
            ) {
                out.append(letter)
                numbers.forEachIndexed { index, value ->
                    if (index > 0) out.append(' ')
                    number(out, value)
                }
            }

            fun arc(
                letter: Char,
                rx: Float,
                ry: Float,
                theta: Float,
                large: Boolean,
                sweep: Boolean,
                x: Float,
                y: Float,
            ) {
                command(letter, rx, ry, theta)
                out.append(if (large) " 1" else " 0").append(if (sweep) " 1 " else " 0 ")
                number(out, x)
                out.append(' ')
                number(out, y)
            }
            for (node in commands) {
                when (node) {
                    is PathNode.Close -> {
                        out.append('Z')
                    }

                    is PathNode.MoveTo -> {
                        command('M', node.x, node.y)
                    }

                    is PathNode.RelativeMoveTo -> {
                        command('m', node.dx, node.dy)
                    }

                    is PathNode.LineTo -> {
                        command('L', node.x, node.y)
                    }

                    is PathNode.RelativeLineTo -> {
                        command('l', node.dx, node.dy)
                    }

                    is PathNode.HorizontalTo -> {
                        command('H', node.x)
                    }

                    is PathNode.RelativeHorizontalTo -> {
                        command('h', node.dx)
                    }

                    is PathNode.VerticalTo -> {
                        command('V', node.y)
                    }

                    is PathNode.RelativeVerticalTo -> {
                        command('v', node.dy)
                    }

                    is PathNode.CurveTo -> {
                        command('C', node.x1, node.y1, node.x2, node.y2, node.x3, node.y3)
                    }

                    is PathNode.RelativeCurveTo -> {
                        command('c', node.dx1, node.dy1, node.dx2, node.dy2, node.dx3, node.dy3)
                    }

                    is PathNode.ReflectiveCurveTo -> {
                        command('S', node.x1, node.y1, node.x2, node.y2)
                    }

                    is PathNode.RelativeReflectiveCurveTo -> {
                        command('s', node.dx1, node.dy1, node.dx2, node.dy2)
                    }

                    is PathNode.QuadTo -> {
                        command('Q', node.x1, node.y1, node.x2, node.y2)
                    }

                    is PathNode.RelativeQuadTo -> {
                        command('q', node.dx1, node.dy1, node.dx2, node.dy2)
                    }

                    is PathNode.ReflectiveQuadTo -> {
                        command('T', node.x, node.y)
                    }

                    is PathNode.RelativeReflectiveQuadTo -> {
                        command('t', node.dx, node.dy)
                    }

                    is PathNode.ArcTo -> {
                        arc(
                            'A',
                            node.horizontalEllipseRadius,
                            node.verticalEllipseRadius,
                            node.theta,
                            node.isMoreThanHalf,
                            node.isPositiveArc,
                            node.arcStartX,
                            node.arcStartY,
                        )
                    }

                    is PathNode.RelativeArcTo -> {
                        arc(
                            'a',
                            node.horizontalEllipseRadius,
                            node.verticalEllipseRadius,
                            node.theta,
                            node.isMoreThanHalf,
                            node.isPositiveArc,
                            node.arcStartDx,
                            node.arcStartDy,
                        )
                    }
                }
            }
            return out.toString()
        }

        /** A number as path data writes it. */
        fun number(
            out: StringBuilder,
            value: Float,
        ) = PathData.number(out, value)

        private fun round4(value: Float): Float = Math.round(value * 10000f) / 10000f
    }
}

package io.rrmobile.kmp.compose.internal

import androidx.compose.foundation.text.input.internal.CoreTextFieldSemanticsModifier
import androidx.compose.foundation.text.input.internal.TextFieldDecoratorModifierNode
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.geometry.isFinite
import androidx.compose.ui.graphics.BlockGraphicsLayerModifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.GraphicsLayerScope
import androidx.compose.ui.graphics.LinearGradient
import androidx.compose.ui.graphics.RadialGradient
import androidx.compose.ui.graphics.ReusableGraphicsLayerScope
import androidx.compose.ui.graphics.SweepGradient
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.painter.ColorPainter
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.graphics.vector.VNode
import androidx.compose.ui.graphics.vector.VectorPainter
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.node.DelegatingNode
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.node.LayoutNode
import androidx.compose.ui.node.NodeCoordinator
import androidx.compose.ui.node.requireLayoutNode
import androidx.compose.ui.platform.InspectableValue
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PlatformImeOptions
import androidx.compose.ui.text.platform.SkikoParagraphIntrinsics
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.TextUnit

/** The keyboard a text field asks for: Compose's own type, and what the app set for this platform only. */
internal class FieldKeyboard(
    val type: KeyboardType,
    val platform: PlatformImeOptions?,
)

/**
 * Every use of a declaration that Compose marks `internal`, and nothing else (feature spec 013,
 * rule 3). The build names Compose's modules as friend modules for this file; a Compose release
 * that changes one of these declarations is found here, by the compiler or by [check].
 *
 * Built against Compose Multiplatform 1.13.0.
 */
internal object ComposeInternals {
    /** The Compose Multiplatform release this file was built with. Keep it the same as `gradle/libs.versions.toml`. */
    const val BUILT_WITH: String = "1.13.0"

    /** The node at the top of the tree that [node] is in: the root of its window or canvas. */
    fun top(node: Modifier.Node): LayoutInfo {
        var current: LayoutNode = node.requireLayoutNode()
        while (true) current = current.parent ?: break
        return current
    }

    /** The children of a node, in the order they are drawn: the last one is drawn on top. */
    fun children(info: LayoutInfo): List<LayoutInfo> = (info as LayoutNode).zSortedChildren.asMutableList()

    /** What the node itself says for accessibility: its text, its role, its state, its test tag. */
    fun semantics(info: LayoutInfo): SemanticsConfiguration? = (info as LayoutNode).semanticsConfiguration

    /**
     * The modifier nodes of a node from the outside in, one for each entry of
     * `LayoutInfo.getModifierInfo()`, in the same order.
     */
    fun modifierNodes(info: LayoutInfo): List<Modifier.Node> {
        val chain = (info as LayoutNode).nodes
        val out = ArrayList<Modifier.Node>()
        var current: Modifier.Node? = chain.head
        val tail = chain.tail
        while (current != null && current !== tail) {
            out.add(current)
            current = current.child
        }
        return out
    }

    /** The parts of a modifier node that draw: the node itself, or the nodes it hands its work to. */
    fun drawNodes(
        node: Modifier.Node,
        into: MutableList<DrawModifierNode>,
    ) {
        if (node is DrawModifierNode) into.add(node)
        if (node is DelegatingNode) node.forEachImmediateDelegate { drawNodes(it, into) }
    }

    /** Where a box of a node was placed in the box around it, with no graphics layer applied. */
    fun position(coordinates: LayoutCoordinates): IntOffset = (coordinates as NodeCoordinator).position

    /**
     * How far the graphics layer a box is placed in moves it. Zero with no layer, and with one that
     * turns or scales the box, and with that of a `graphicsLayer`, which the reader reads as one.
     */
    fun layerMove(coordinates: LayoutCoordinates): Offset {
        val coordinator = coordinates as NodeCoordinator
        val layer = coordinator.layer ?: return Offset.Zero
        val moved = layer.mapOffset(Offset.Zero, inverse = false)
        val corner = Offset(coordinator.size.width.toFloat(), coordinator.size.height.toFloat())
        val onlyMoves = moved.isFinite && (layer.mapOffset(corner, inverse = false) - moved - corner).getDistance() < NEAR
        return if (moved != Offset.Zero && onlyMoves && !isInGraphicsLayer(coordinator)) moved else Offset.Zero
    }

    private fun isInGraphicsLayer(coordinator: NodeCoordinator): Boolean {
        val around = coordinator.parentCoordinates as? NodeCoordinator
        val placedBy =
            around
                ?.layoutNode
                ?.getModifierInfo()
                ?.lastOrNull { it.coordinates === around }
                ?.modifier
        return (placedBy as? InspectableValue)?.nameFallback == "graphicsLayer"
    }

    /** Whether the node holds a view of the platform's own, such as a Swing component on the desktop. */
    fun holdsNativeView(info: LayoutInfo): Boolean = (info as LayoutNode).interopViewFactoryHolder != null

    /** The node that [coordinates] are of: where a composable of the SDK's stands in the tree. */
    fun layoutInfo(coordinates: LayoutCoordinates): LayoutInfo? = (coordinates as? NodeCoordinator)?.layoutNode

    /** The values a `graphicsLayer { }` block sets, or `null` when the node is no such layer. */
    fun layerBlock(
        node: Modifier.Node,
        size: Size,
        density: Density,
    ): GraphicsLayerScope? {
        if (node !is BlockGraphicsLayerModifier) return null
        val scope = ReusableGraphicsLayerScope()
        scope.size = size
        scope.graphicsDensity = density
        node.layerBlock(scope)
        return scope
    }

    /** A picture drawn from paths: its own space, and what the reader needs to draw it into a canvas of its own. */
    class Vector(
        internal val root: VNode,
        val width: Float,
        val height: Float,
        val autoMirror: Boolean,
        val tint: ColorFilter?,
    )

    /** The paths of a picture, or `null` for a painter that draws no vector picture. */
    fun vector(painter: Painter): Vector? {
        if (painter !is VectorPainter) return null
        val size = painter.viewportSize
        return Vector(painter.vector.root, size.width, size.height, painter.autoMirror, painter.intrinsicColorFilter)
    }

    /** Draws the picture's paths, in the picture's own space, into [scope]. */
    fun drawVector(
        vector: Vector,
        scope: DrawScope,
    ) {
        with(vector.root) { scope.draw() }
    }

    /** A gradient's colors, stops and points. `null` for a brush that is no linear or radial gradient. */
    fun gradient(brush: Brush): Gradient? =
        when (brush) {
            is LinearGradient -> Gradient(true, brush.colors, brush.stops, brush.start, brush.end, 0f)
            is RadialGradient -> Gradient(false, brush.colors, brush.stops, brush.center, Offset.Unspecified, brush.radius)
            else -> null
        }

    /** The first color of a gradient of any kind, for where the format records one color. */
    fun firstColor(brush: Brush): Color? =
        when (brush) {
            is LinearGradient -> brush.colors.firstOrNull()
            is RadialGradient -> brush.colors.firstOrNull()
            is SweepGradient -> brush.colors.firstOrNull()
            else -> null
        }

    /**
     * The keyboard a text field asks for, which says what kind of input it is. [modifier] is one
     * of the field's modifiers and [node] its node. `null` for any other modifier, and for a
     * field that asks for no keyboard of its own.
     *
     * Both classes are Compose's own text fields: the one made from a value and a callback keeps
     * its keyboard in a modifier, the one made from a `TextFieldState` in a node. [check] does not
     * use this: a release without them loses the kind of an input, not the reading.
     */
    fun keyboard(
        modifier: Modifier,
        node: Modifier.Node?,
    ): FieldKeyboard? =
        when {
            modifier is CoreTextFieldSemanticsModifier -> {
                modifier.imeOptions.let { FieldKeyboard(it.keyboardType, it.platformImeOptions) }
            }

            node is TextFieldDecoratorModifierNode -> {
                node.keyboardOptions.let { FieldKeyboard(it.keyboardType, it.platformImeOptions) }
            }

            else -> {
                null
            }
        }

    /**
     * The font size a text was laid out with, where it is not the size in its style: a text that
     * is sized to fit its box (`autoSize`) is laid out at a size Compose chose, and the layout it
     * hands out carries the style as the app wrote it. `null` for a text of more than one
     * paragraph. [check] does not use this: a release without it loses the fitted size only.
     */
    fun laidOutFontSize(layout: TextLayoutResult): TextUnit? {
        val paragraph =
            layout.multiParagraph.intrinsics.infoList
                .singleOrNull()
                ?.intrinsics as? SkikoParagraphIntrinsics ?: return null
        return paragraph.layouter().textStyle.fontSize
    }

    /**
     * Uses every declaration above once, so that a Compose release in which one is gone fails
     * here, where it is caught, and not in the middle of a reading.
     */
    fun check(node: Modifier.Node) {
        val top = top(node)
        children(top)
        semantics(top)
        modifierNodes(top)
        position(top.coordinates)
        layerMove(top.coordinates)
        holdsNativeView(top)
        drawNodes(node, ArrayList())
        vector(ColorPainter(Color.Black))
        layerBlock(node, Size.Zero, Density(1f))
        gradient(Brush.linearGradient(listOf(Color.Black, Color.White)))
        firstColor(Brush.sweepGradient(listOf(Color.Black, Color.White)))
    }

    class Gradient(
        val linear: Boolean,
        val colors: List<Color>,
        val stops: List<Float>?,
        /** The start of a linear gradient, or the center of a radial one. */
        val from: Offset,
        val to: Offset,
        val radius: Float,
    )
}

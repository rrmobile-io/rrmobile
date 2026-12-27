package io.rrmobile.kmp.compose.internal.boxes

import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.node.DrawModifierNode
import androidx.compose.ui.platform.InspectableValue
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.toSize
import io.rrmobile.kmp.compose.ImageUrlElement
import io.rrmobile.kmp.compose.MarkerElement
import io.rrmobile.kmp.compose.internal.ComposeInternals
import io.rrmobile.kmp.compose.internal.DRAWING_PART
import io.rrmobile.kmp.compose.internal.EXTRA_PART
import io.rrmobile.kmp.compose.internal.NEAR
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.compose.internal.drawing.DrawRecorder
import io.rrmobile.kmp.compose.internal.number
import io.rrmobile.kmp.internal.Wireframe
import kotlin.math.abs

private const val MAX_SHAPES = 200
private const val MAX_DRAWINGS = 100

/** The modifiers whose drawing code is recorded as a drawing, by the names they say. */
private val DRAWING_CODE = setOf("drawBehind", "drawWithContent", "drawWithCache")

/** A background by the name it says: its class's with Compose's switch for its tools off, its own with it on. */
private val BACKGROUNDS = setOf("BackgroundElement", "background")

/** The modifiers that are read as the style of a box, also inside a progress indicator. */
private val BOX_MODIFIERS = BACKGROUNDS + "border"

/** Reads the boxes of a node from its modifiers, and what is drawn in each. */
internal class BoxReader(
    private val state: ReadState,
) {
    private val scale get() = state.scale
    private val tree get() = state.tree
    private val styles = BoxStyles(state)

    /** The picture the node paints, found while its modifiers are read. */
    var picture: Picture? = null
        private set

    /** True when drawing code of the node drew something that is not recorded, found while its modifiers are read. */
    var leftOut = false
        private set

    /**
     * The boxes of a node, with what its modifiers say and draw. [shapes] is false for a text and
     * an input, whose drawing is not read. [code] is false where drawing code is not run, and
     * [progress] is true in a progress indicator, where a drawing node of a library's own is run
     * like drawing code (specs/platforms/android.md, "Controls", rule 4).
     */
    fun boxes(
        info: LayoutInfo,
        modifiers: List<androidx.compose.ui.layout.ModifierInfo>,
        nodes: List<Modifier.Node>?,
        shapes: Boolean,
        code: Boolean,
        progress: Boolean,
    ): List<Box> {
        picture = null
        leftOut = false
        val boxes = ArrayList<Box>()
        val drawNodes = ArrayList<DrawModifierNode>()
        var parts = EXTRA_PART
        var drawings = 0
        for ((index, entry) in modifiers.withIndex()) {
            val modifier = entry.modifier
            if (modifier is MarkerElement || modifier is ImageUrlElement) continue
            val box =
                boxes.lastOrNull()?.takeIf { it.coordinates === entry.coordinates }
                    ?: Box(entry.coordinates, boxes.size).also { boxes.add(it) }
            val size = entry.coordinates.size.toSize()
            val described = modifier as? InspectableValue
            val name = described?.nameFallback
            val node = nodes?.get(index)
            when (name) {
                "graphicsLayer" -> {
                    val values = valuesOf(described)
                    // A layer made with a block says only its block: what that sets is read from its node, below.
                    if ("block" !in values) {
                        styles.layer(
                            box,
                            size,
                            info,
                            alpha = values["alpha"] as? Float ?: 1f,
                            scaleX = values["scaleX"] as? Float ?: 1f,
                            scaleY = values["scaleY"] as? Float ?: 1f,
                            rotation = values["rotationZ"] as? Float ?: 0f,
                            moveX = values["translationX"] as? Float ?: 0f,
                            moveY = values["translationY"] as? Float ?: 0f,
                            elevation = values["shadowElevation"] as? Float ?: 0f,
                            shape = values["shape"] as? Shape,
                            clip = values["clip"] as? Boolean ?: false,
                            origin = values["transformOrigin"] as? TransformOrigin,
                        )
                        continue
                    }
                }

                "shadow" -> {
                    val values = valuesOf(described)
                    val elevation = (values["elevation"] as? Dp)?.value ?: 0f
                    if (elevation > 0f) box.style["elevation"] = number(elevation)
                    val shape = values["shape"] as? Shape
                    if (shape != null) styles.radius(box, shape, size, info)
                    if (values["clip"] == true) box.style["clip"] = true
                    continue
                }

                "paint" -> {
                    val values = valuesOf(described)
                    picture =
                        Picture(
                            values["painter"] as? Painter,
                            values["contentScale"] as? ContentScale,
                            values["colorFilter"] as? ColorFilter,
                        )
                    val alpha = values["alpha"] as? Float ?: 1f
                    if (alpha < 1f) box.style["opacity"] = number(alpha)
                    continue
                }

                // A border says its width, its color and its shape, whatever its shape is.
                "border" -> {
                    if (styles.border(box, valuesOf(described), size, info)) continue
                }
            }
            if (node == null) continue
            val layer =
                try {
                    ComposeInternals.layerBlock(node, size, info.density)
                } catch (_: Throwable) {
                    null
                }
            if (layer != null) {
                styles.layer(
                    box,
                    size,
                    info,
                    layer.alpha,
                    layer.scaleX,
                    layer.scaleY,
                    layer.rotationZ,
                    layer.translationX,
                    layer.translationY,
                    layer.shadowElevation,
                    layer.shape,
                    layer.clip,
                    layer.transformOrigin,
                )
                continue
            }
            if (!shapes) continue
            drawNodes.clear()
            ComposeInternals.drawNodes(node, drawNodes)
            // What a node draws with `Canvas`, `drawBehind`, `drawWithContent` or `drawWithCache` is
            // a drawing made in code (feature spec 013, rule 12; specs/platforms/android.md,
            // "Images and placeholders", rules 4 and 5). Those three modifiers say their names.
            if (name in DRAWING_CODE || (progress && name !in BOX_MODIFIERS)) {
                if (!code) continue
                for (drawNode in drawNodes) {
                    if (drawings >= MAX_DRAWINGS) break
                    val part = DRAWING_PART + 2 * drawings++
                    val drawn = DrawRecorder.drawing(drawNode, size, info.density, info.layoutDirection, state.longestDrawing) ?: continue
                    if (drawn.leftOut) {
                        leftOut = true
                        box.leftOut = true
                    }
                    // What an outer modifier draws before its content comes first, and what it draws after comes last.
                    drawn.behind?.let { box.under.add(drawingImage(info, part, size, it)) }
                    drawn.over?.let { box.over.add(0, drawingImage(info, part + 1, size, it)) }
                }
                continue
            }
            for (drawNode in drawNodes) {
                // A background of a shape that is no rounded rectangle is recorded as a rectangle
                // (specs/platforms/android.md, "What Compose does not give").
                val shapes =
                    DrawRecorder.shapes(drawNode, size, info.density, info.layoutDirection, anyShapeIsItsBox = name in BACKGROUNDS)
                        ?: continue
                for (shape in shapes) {
                    if (parts - EXTRA_PART >= MAX_SHAPES) break
                    if (styles.drawn(box, shape, size, info, parts)) parts++
                }
            }
        }
        if (boxes.isEmpty() || boxes.last().coordinates !== info.coordinates) boxes.add(Box(info.coordinates, boxes.size))
        boxes.last().content = true
        return boxes
    }

    /** An image that holds one drawing made in code, in the box it was drawn in. */
    private fun drawingImage(
        info: LayoutInfo,
        part: Int,
        size: Size,
        drawing: Map<String, Any?>,
    ): Wireframe {
        val image = Wireframe(id(info, part), "image")
        image.width = (size.width / scale).toDouble()
        image.height = (size.height / scale).toDouble()
        image.props["vector"] = drawing
        state.drawnImages.add(image)
        return image
    }

    /**
     * All that a node with no children drew in code, as one drawing: when it drew in one box,
     * and nothing else is drawn there. The images that held the parts are taken out of the box.
     */
    fun leafDrawing(kept: List<Box>): Map<String, Any?>? {
        val inner = kept.last()
        val all = inner.under + inner.over
        if (all.isEmpty() || all.any { it !in state.drawnImages }) return null
        for (index in 0 until kept.lastIndex) {
            if (kept[index].under.any { it in state.drawnImages } || kept[index].over.any { it in state.drawnImages }) return null
        }
        val children = ArrayList<Any?>()
        for (image in all) children.addAll(((image.props["vector"] as? Map<*, *>)?.get("children") as? List<*>) ?: return null)
        val first = all[0].props["vector"] as? Map<*, *> ?: return null
        inner.under.clear()
        inner.over.clear()
        return linkedMapOf("width" to first["width"], "height" to first["height"], "children" to children)
    }

    /**
     * The boxes that become wireframes. Boxes that lie on each other are one where that looks
     * the same; a box that shows nothing is left out, but for the one the content is in.
     */
    fun keptBoxes(
        boxes: List<Box>,
        typed: Boolean,
        keepLeftOut: Boolean,
    ): List<Box> {
        val merged = ArrayList<Box>()
        for (box in boxes) {
            val before = merged.lastOrNull()
            if (before != null && sameBox(before, box) && !keepsItsSize(before, box, typed)) {
                before.take(box)
            } else {
                merged.add(box)
            }
        }
        for (box in merged) box.style.remove(BACKGROUND)
        val kept = merged.filter { it.shows || (typed && it.content) || (keepLeftOut && it.leftOut) }
        return kept.ifEmpty { listOf(merged.first()) }
    }

    /** A text, an input, an image and a drawing keep their size inside a box that is cut to a part of itself. */
    private fun keepsItsSize(
        outer: Box,
        inner: Box,
        typed: Boolean,
    ): Boolean = outer.part != null && ((typed && inner.content) || inner.under.isNotEmpty() || inner.over.isNotEmpty())

    private fun sameBox(
        outer: Box,
        inner: Box,
    ): Boolean {
        if (outer.coordinates.size != inner.coordinates.size) return false
        if (inner.moveX != 0f || inner.moveY != 0f) return false
        // An opacity or a turn holds for what is inside it only: not for a background around it.
        if (inner.layered && outer.painted) return false
        // A box that is cut to a part of itself moves in to that part, and what is around it does not.
        if (inner.part != null && (outer.painted || "clip" in outer.style)) return false
        for ((key, value) in inner.style) {
            val other = outer.style[key]
            if (key != BACKGROUND && other != null && other != value) return false
        }
        if (BACKGROUND in inner.style && ("backgroundColor" in outer.style || "backgroundGradient" in outer.style)) return false
        if ("backgroundGradient" in inner.style && "backgroundColor" in outer.style) return false
        val at = tree.offset(inner.coordinates, outer.coordinates)
        return abs(at.x) < NEAR && abs(at.y) < NEAR
    }

    private fun id(
        info: LayoutInfo,
        part: Int,
    ): Int = state.id(info, part)
}

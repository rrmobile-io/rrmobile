package io.rrmobile.android.compose.internal.boxes

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import io.rrmobile.android.compose.internal.style.LayerStyle
import io.rrmobile.android.compose.internal.style.StyleReader
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.Wireframe

/**
 * One box of a view that draws something, with the style it draws. [frame] is the
 * coordinates that the contents of the box's wireframe are measured in.
 */
internal class Layer(
    val box: LayoutCoordinates,
    val style: LayerStyle,
    var frame: LayoutCoordinates,
    var scrollBox: LayoutCoordinates?,
)

/**
 * The wireframes of the boxes around the box of the view itself, each inside the one before, from
 * [top] to [innermost]. What the innermost one holds is measured in [frame].
 */
internal class Wrappers(
    private val layers: List<Layer>,
    private val top: Wireframe,
    private val innermost: Wireframe,
    val frame: LayoutCoordinates,
) {
    /** Puts [inside] in the innermost one, moves each in to the part its clip leaves, and returns the outermost. */
    fun around(
        inside: Wireframe?,
        placing: Placing,
    ): Wireframe {
        if (inside != null) innermost.add(inside)
        var wrapper: Wireframe? = top
        for (layer in layers) {
            val current = wrapper ?: break
            layer.style.clipPart?.let { placing.cutTo(current, it) }
            wrapper = current.children?.firstOrNull()
        }
        return top
    }
}

/** Finds the boxes of a view that draw something, and records the ones around the view's own as wireframes. */
internal class LayerReader(
    private val ids: IdRegistry,
    private val styles: StyleReader,
    private val placing: Placing,
) {
    /**
     * The boxes of [node] that draw something, from the outside in. Modifiers that share a box
     * come one after another, and the last of them is the layout modifier the box belongs to. It
     * may place the next box in in a graphics layer: a layout modifier the style reader does not
     * know is asked for that layer (Material's carousel parallax clips its items that way).
     */
    fun layersOf(
        node: LayoutInfo,
        modifiers: List<ModifierInfo>,
    ): ArrayList<Layer> {
        val layers = ArrayList<Layer>()
        var box: LayoutCoordinates? = null
        var style: LayerStyle? = null
        var previous: ModifierInfo? = null

        fun finish() {
            val finishedBox = box ?: return
            val finished = style ?: return
            if (finished.isEmpty) return
            // A graphics layer's transform and a scrolling box's offset sit between the box and
            // the next box in, so what is inside is measured from that next box.
            val shifts = finished.hasLayer || finished.scroll
            val outer = layers.lastOrNull()
            if (outer != null && outer.style.canMerge(finished) && sameBox(outer.frame, outer.box, finishedBox)) {
                outer.style.merge(finished)
                if (shifts) outer.frame = inside(finishedBox, node)
                if (finished.scroll) outer.scrollBox = finishedBox
            } else {
                layers
                    .add(
                        Layer(
                            finishedBox,
                            finished,
                            if (shifts) inside(finishedBox, node) else finishedBox,
                            if (finished.scroll) finishedBox else null,
                        ),
                    )
            }
        }
        for (info in modifiers) {
            val modifier = info.modifier
            // Modifiers that share coordinates draw in the same box. A graphics layer is the
            // exception: what comes before it is drawn outside the layer, so it starts a new one.
            val startsLayer = styles.isLayer(modifier) && style?.isEmpty == false
            if (info.coordinates !== box || startsLayer) {
                val placed = info.coordinates !== box && previous != null && !styles.isLayer(previous.modifier)
                finish()
                box = info.coordinates
                style = LayerStyle().also { if (placed) styles.placedLayer(info.coordinates, node, it) }
            }
            style?.let { styles.read(modifier, info.coordinates.size, node, it) }
            previous = info
        }
        // The last modifier is a layout modifier: it places the node's own box, where none draws.
        val last = previous
        if (last != null && box !== node.coordinates && !styles.isLayer(last.modifier)) {
            finish()
            box = node.coordinates
            style = LayerStyle().also { styles.placedLayer(node.coordinates, node, it) }
        }
        finish()
        return layers
    }

    /** Records [layers], the boxes of [node] around its own, from the outside in. Null when there are none. */
    fun wrap(
        node: LayoutInfo,
        layers: List<Layer>,
        parentFrame: LayoutCoordinates?,
        rootX: Float,
        rootY: Float,
    ): Wrappers? {
        var frame = parentFrame
        var top: Wireframe? = null
        var innermost: Wireframe? = null
        for ((index, layer) in layers.withIndex()) {
            val wrapper = placing.place(ids.layer(node, index), Wireframe.TYPE_VIEW, frame, layer.box, rootX, rootY)
            wrapper.style = LinkedHashMap<String, Any?>().also(layer.style::writeTo)
            scroll(layer, node, wrapper)
            if (top == null) top = wrapper else innermost?.add(wrapper)
            innermost = wrapper
            frame = layer.frame
        }
        return if (top == null || innermost == null || frame == null) null else Wrappers(layers, top, innermost, frame)
    }

    /** Writes how far a scrolling box has moved its content. */
    fun scroll(
        layer: Layer,
        node: LayoutInfo,
        wireframe: Wireframe,
    ) {
        val scrollBox = layer.scrollBox ?: return
        // The content is the next box in, and the scrolling box places it up and to the left.
        val offset = scrollBox.localPositionOf(inside(scrollBox, node), Offset.Zero)
        if (layer.style.scrollVertical) {
            wireframe.put("scrollY", placing.points(-offset.y))
        } else {
            wireframe.put("scrollX", placing.points(-offset.x))
        }
    }
}

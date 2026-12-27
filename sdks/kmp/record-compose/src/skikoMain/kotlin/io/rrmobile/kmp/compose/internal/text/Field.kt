package io.rrmobile.kmp.compose.internal.text

import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.unit.IntSize
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.compose.internal.Tree
import io.rrmobile.kmp.internal.Wireframe

/**
 * A text field that is recorded as a view with its [input] inside, in the box of its letters.
 * [letters] is the node that shows them, and [height] how high they are, in pixels: `null` is as
 * high as that node.
 */
internal class Field(
    val input: Wireframe,
    val letters: LayoutInfo,
    private val height: Float?,
) {
    /** The input in the place of the node that shows its letters, inside [parent]. */
    fun place(
        state: ReadState,
        parent: LayoutCoordinates?,
    ): Wireframe {
        val box = letters.getModifierInfo().firstOrNull()?.coordinates ?: letters.coordinates
        val at = if (parent == null) Offset.Zero else state.tree.offset(box, parent)
        input.x = (at.x / state.scale).toDouble()
        input.y = (at.y / state.scale).toDouble()
        input.width = (box.size.width / state.scale).toDouble()
        input.height = (minOf(box.size.height.toFloat(), height ?: Float.MAX_VALUE) / state.scale).toDouble()
        return input
    }

    /**
     * The field as it is recorded, once [view], the view around the input, holds everything in the
     * field. A field with nothing but its letters is the input alone.
     */
    fun within(view: Wireframe): Wireframe {
        val alone = view.children.singleOrNull() === input && view.style.isEmpty() && view.props.keys.all { it == "identifier" }
        if (!alone) return view
        input.x += view.x
        input.y += view.y
        input.props.putAll(view.props)
        return input
    }
}

/**
 * The field of [read], which [node] is, or `null` when nothing in it shows its letters as Compose
 * does, such as a field that draws a box for each digit: that one is the input itself.
 *
 * Every text field of Compose shows its letters in a node that holds a node of exactly the size
 * they were laid out at, with nothing in it. The outer one is the part they are seen through.
 */
internal fun fieldOf(
    node: LayoutInfo,
    read: InputRead,
    input: Wireframe,
    tree: Tree,
): Field? {
    val layout = read.layout
    val letters = if (layout == null) null else holderOf(node, node, layout.size, tree)
    // One line is as high as its letters, also in a field that is higher. Several lines have the room there is.
    return letters?.let { Field(input, it, layout?.multiParagraph?.height?.takeIf { read.type != "textarea" }) }
}

private fun holderOf(
    node: LayoutInfo,
    field: LayoutInfo,
    size: IntSize,
    tree: Tree,
): LayoutInfo? =
    tree.children(node).asSequence().filter { it.isAttached && it.isPlaced }.firstNotNullOfOrNull { child ->
        if (node !== field && child.coordinates.size == size && isEmpty(child, tree)) node else holderOf(child, field, size, tree)
    }

/** True for a node with nothing in it, and false for a text, such as a hint: it can have the size of the letters. */
private fun isEmpty(
    node: LayoutInfo,
    tree: Tree,
): Boolean = tree.children(node).isEmpty() && tree.semantics(node)?.contains(SemanticsProperties.Text) != true

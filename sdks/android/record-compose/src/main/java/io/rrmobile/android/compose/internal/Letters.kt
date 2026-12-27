package io.rrmobile.android.compose.internal

import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.unit.IntSize
import io.rrmobile.android.InputKind

/** The view inside a text field that shows its letters, and how high they are, in pixels. `null` is as high as the view. */
internal class Letters(
    val node: LayoutInfo,
    val height: Float?,
)

/**
 * Finds the view that shows the letters of [field], which were laid out as [layout].
 *
 * Every text field of Compose shows them in a view that holds a view of exactly the layout's size
 * with nothing in it. The outer one is the part of the field the letters are seen through. A field
 * that shows its value its own way, such as a box for each digit, has none.
 */
internal fun lettersOf(
    field: LayoutInfo,
    layout: TextLayoutResult?,
    kind: InputKind?,
): Letters? {
    val node = if (layout == null) null else holderOf(field, field, layout.size)
    // One line is as high as its letters, also in a field that is higher. Several lines have the room there is.
    return node?.let { Letters(it, layout?.multiParagraph?.height?.takeIf { kind != InputKind.Textarea }) }
}

/** The view in [node] that holds an empty view of [size], in the order the views are drawn. */
private fun holderOf(
    node: LayoutInfo,
    field: LayoutInfo,
    size: IntSize,
): LayoutInfo? {
    val children = ArrayList<LayoutInfo>()
    ComposeInternals.childrenOf(node, children)
    return children.asSequence().filter { it.isAttached && it.isPlaced && !it.isDeactivated }.firstNotNullOfOrNull { child ->
        if (node !== field && child.coordinates.size == size && isEmpty(child)) node else holderOf(child, field, size)
    }
}

/** True for a view with nothing in it, and false for a text, such as a hint: it can have the size of the letters. */
private fun isEmpty(node: LayoutInfo): Boolean {
    val children = ArrayList<LayoutInfo>(0)
    ComposeInternals.childrenOf(node, children)
    return children.isEmpty() && ComposeInternals.semanticsOf(node)?.contains(SemanticsProperties.Text) != true
}

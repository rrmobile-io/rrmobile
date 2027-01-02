package io.rrmobile.kmp.compose.internal.controls

import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import io.rrmobile.kmp.compose.internal.boxes.Box
import io.rrmobile.kmp.internal.Wireframe
import kotlin.math.abs

internal class Scroll(
    val x: Double,
    val y: Double,
    val contentWidth: Double?,
    val contentHeight: Double?,
    val lazy: Boolean,
    val step: Int,
    val horizontal: Boolean,
    val vertical: Boolean,
) {
    /** Whether [inner] is moved by the scroll and [outer], the box around it, is not. */
    fun isBetween(
        outer: Box,
        inner: Box,
    ): Boolean = outer.last < step && inner.index >= step

    fun into(props: MutableMap<String, Any?>) {
        if (horizontal) props["scrollX"] = Wireframe.point(x)
        if (vertical) props["scrollY"] = Wireframe.point(y)
        if (contentWidth != null) props["contentWidth"] = Wireframe.point(contentWidth)
        if (contentHeight != null) props["contentHeight"] = Wireframe.point(contentHeight)
    }
}

internal fun scrollOf(
    semantics: SemanticsConfiguration?,
    boxes: List<Box>,
    scale: Float,
): Scroll? {
    if (semantics == null) return null
    val vertical = semantics.getOrNull(SemanticsProperties.VerticalScrollAxisRange)
    val horizontal = semantics.getOrNull(SemanticsProperties.HorizontalScrollAxisRange)
    if (vertical == null && horizontal == null) return null
    // A lazy layout can be asked for an item by its index; a scrolling column cannot.
    val lazy = semantics.contains(SemanticsActions.ScrollToIndex) || semantics.contains(SemanticsProperties.IndexForKey)
    // How far a lazy layout has scrolled is Compose's guess, and is not recorded: its items stay
    // where the screen shows them.
    val x = if (lazy) 0f else horizontal?.value?.invoke() ?: 0f
    val y = if (lazy) 0f else vertical?.value?.invoke() ?: 0f
    val reachX = horizontal?.maxValue?.invoke() ?: 0f
    val reachY = vertical?.maxValue?.invoke() ?: 0f
    // The content is the first box that is larger than the box around it by how far it can move.
    var step = boxes.size
    for (index in 1 until boxes.size) {
        val outer = boxes[index - 1].coordinates.size
        val inner = boxes[index].coordinates.size
        val grewX = reachX > 0f && reachX.isFinite() && abs(inner.width - outer.width - reachX) < 1.5f
        val grewY = reachY > 0f && reachY.isFinite() && abs(inner.height - outer.height - reachY) < 1.5f
        if (grewX || grewY) {
            step = index
            break
        }
    }
    val viewport = boxes[(step - 1).coerceIn(0, boxes.lastIndex)].coordinates.size
    return Scroll(
        (x / scale).toDouble(),
        (y / scale).toDouble(),
        if (horizontal != null && reachX.isFinite()) ((viewport.width + reachX) / scale).toDouble() else null,
        if (vertical != null && reachY.isFinite()) ((viewport.height + reachY) / scale).toDouble() else null,
        lazy,
        step,
        horizontal != null,
        vertical != null,
    )
}

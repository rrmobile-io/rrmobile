package io.rrmobile.kmp.compose.internal.boxes

import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.LayoutCoordinates
import io.rrmobile.kmp.internal.Wireframe

/** Kept in a box's style while its boxes are read, and taken out before it is recorded. */
internal const val BACKGROUND = "\u0000background"

private val PAINT_KEYS = listOf("backgroundColor", "backgroundGradient", "borderWidth", "elevation", "shadow")

/** One box of a node: the place of one layout step of its modifiers. */
internal class Box(
    val coordinates: LayoutCoordinates,
    val index: Int,
) {
    val style = LinkedHashMap<String, Any?>()
    var moveX = 0f
    var moveY = 0f
    var layered = false

    /**
     * The part of the box its clip leaves, in pixels, when that is not the whole box: the mask of an
     * item in one of Material's carousels (specs/platforms/android.md, "Boxes of one view", rule 14).
     */
    var part: Rect? = null
    var content = false
    val under = ArrayList<Wireframe>()
    val over = ArrayList<Wireframe>()
    var last = index
    var extra: MutableMap<String, Any?>? = null

    /** True when drawing code drew something in this box that is not recorded. */
    var leftOut = false

    /** Makes this box and [inner], the next one in, one. */
    fun take(inner: Box) {
        for ((key, value) in inner.style) if (key !in style) style[key] = value
        under.addAll(inner.under)
        // What the inner box draws over the content is under what the outer one draws over it.
        over.addAll(0, inner.over)
        leftOut = leftOut || inner.leftOut
        layered = layered || inner.layered
        part = part ?: inner.part
        content = content || inner.content
        last = inner.index
    }

    val painted: Boolean get() = PAINT_KEYS.any { it in style } || under.isNotEmpty() || over.isNotEmpty()
    val shows: Boolean get() = style.isNotEmpty() || under.isNotEmpty() || over.isNotEmpty()
}

internal fun paints(wireframe: Wireframe): Boolean = PAINT_KEYS.any { it in wireframe.style }

/** Where what a node says of this box is written: with the node's own [props] for the innermost of [kept]. */
internal fun Box.props(
    props: MutableMap<String, Any?>,
    kept: List<Box>,
): MutableMap<String, Any?> {
    if (this === kept.last()) return props
    return extra ?: LinkedHashMap<String, Any?>().also { extra = it }
}

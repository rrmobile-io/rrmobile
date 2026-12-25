package io.rrmobile.android.compose

import androidx.compose.ui.Modifier
import androidx.compose.ui.node.ModifierNodeElement
import androidx.compose.ui.platform.InspectorInfo

/** Blocks this view: a placeholder of the same size is recorded in its place, and nothing inside it. */
public fun Modifier.rrBlock(): Modifier = this then MarkerElement(MarkerElement.BLOCK, null)

/** Ignores this input: it is recorded, but changes to its value are not. */
public fun Modifier.rrIgnore(): Modifier = this then MarkerElement(MarkerElement.IGNORE, null)

/** Masks all text and input values in this view and in every view inside it. */
public fun Modifier.rrMask(): Modifier = this then MarkerElement(MarkerElement.MASK, null)

/** Records text and input values in this view, and in every view inside it, as they are. */
public fun Modifier.rrUnmask(): Modifier = this then MarkerElement(MarkerElement.UNMASK, null)

/**
 * Tells the recorder the address of the network image this view shows. The recorder never
 * records pixels, so without this an image is an empty box in the replay. A null [url] does nothing.
 */
public fun Modifier.rrImageUrl(url: String?): Modifier = if (url == null) this else this then MarkerElement(MarkerElement.IMAGE_URL, url)

/**
 * What the modifiers above leave on a view. It does nothing to the view; the recorder finds it
 * in the view's list of modifiers.
 */
internal class MarkerElement(
    val control: Int,
    val url: String?,
) : ModifierNodeElement<MarkerNode>() {
    override fun create(): MarkerNode = MarkerNode()

    override fun update(node: MarkerNode) {}

    override fun equals(other: Any?): Boolean = other is MarkerElement && other.control == control && other.url == url

    override fun hashCode(): Int = control * 31 + (url?.hashCode() ?: 0)

    override fun InspectorInfo.inspectableProperties() {
        name =
            when (control) {
                BLOCK -> "rrBlock"
                IGNORE -> "rrIgnore"
                MASK -> "rrMask"
                UNMASK -> "rrUnmask"
                else -> "rrImageUrl"
            }
    }

    companion object {
        const val BLOCK = 1
        const val IGNORE = 2
        const val MASK = 4
        const val UNMASK = 8
        const val IMAGE_URL = 16
    }
}

internal class MarkerNode : Modifier.Node()

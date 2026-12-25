package io.rrmobile.kmp.compose

import androidx.compose.ui.Modifier
import androidx.compose.ui.node.ModifierNodeElement
import io.rrmobile.kmp.internal.Marker

public actual fun Modifier.rrBlock(): Modifier = this then MarkerElement(Marker.Block)

public actual fun Modifier.rrIgnore(): Modifier = this then MarkerElement(Marker.Ignore)

public actual fun Modifier.rrMask(): Modifier = this then MarkerElement(Marker.Mask)

public actual fun Modifier.rrUnmask(): Modifier = this then MarkerElement(Marker.Unmask)

/** The image URL marker (specs/platforms/kmp.md, "Image URLs"). With `null` the node carries no marker. */
public actual fun Modifier.rrImageUrl(url: String?): Modifier = if (url == null) this else this then ImageUrlElement(url)

/** A marker is a modifier that does nothing: the reader finds it among a node's modifiers. */
internal data class MarkerElement(
    val marker: Marker,
) : ModifierNodeElement<MarkerNode>() {
    override fun create(): MarkerNode = MarkerNode()

    override fun update(node: MarkerNode) {}
}

internal class MarkerNode : Modifier.Node()

/** The image URL marker: like the other markers it does nothing, and the reader finds it among a node's modifiers. */
internal data class ImageUrlElement(
    val url: String,
) : ModifierNodeElement<MarkerNode>() {
    override fun create(): MarkerNode = MarkerNode()

    override fun update(node: MarkerNode) {}
}

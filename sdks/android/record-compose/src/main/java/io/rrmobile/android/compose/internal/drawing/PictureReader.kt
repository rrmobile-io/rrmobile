package io.rrmobile.android.compose.internal.drawing

import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import io.rrmobile.android.compose.internal.ContentReader
import io.rrmobile.android.internal.Wireframe

/** Writes the picture that a view shows with a painter, or loads from an address. */
internal class PictureReader(
    private val contents: ContentReader,
    private val vectors: VectorReader,
) {
    /** A picture with an address has the address, and any other one the vector drawing it is, where it is one. */
    fun read(
        node: LayoutInfo,
        painter: ModifierInfo?,
        imageUrl: String?,
        wireframe: Wireframe,
    ) {
        wireframe.src = imageUrl
        painter?.let { contents.fit(it.modifier) }?.let { wireframe.put("fit", it) }
        if (imageUrl == null) painter?.let { vectors.read(it.modifier, node.layoutDirection) }?.let { wireframe.put("vector", it) }
    }
}

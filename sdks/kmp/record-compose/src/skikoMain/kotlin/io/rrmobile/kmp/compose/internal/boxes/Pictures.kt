package io.rrmobile.kmp.compose.internal.boxes

import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.BlendModeColorFilter
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.unit.LayoutDirection
import io.rrmobile.kmp.compose.internal.ComposeInternals
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.compose.internal.drawing.DrawRecorder
import io.rrmobile.kmp.compose.internal.hex
import io.rrmobile.kmp.compose.internal.number

internal class Picture(
    val painter: Painter?,
    val scale: ContentScale?,
    val filter: ColorFilter?,
)

/** What an image wireframe says of the picture its node paints. */
internal class PictureReader(
    private val state: ReadState,
) {
    private val scale get() = state.scale
    private val tree get() = state.tree
    private val privacy get() = state.privacy

    /** The paths of the pictures on screen, kept for as long as their painters are drawn: an icon is read once. */
    private val vectors = HashMap<Painter, List<Map<String, Any?>>?>()
    private var drawnPainters = HashSet<Painter>()

    fun begin() {
        drawnPainters = HashSet()
    }

    fun forget() = vectors.clear()

    /** Forgets the pictures that left the screen. */
    fun end() {
        vectors.keys.retainAll(drawnPainters)
    }

    /** What an image wireframe says of its picture: how it fits, and its paths when it is drawn from paths. */
    private fun pictureInto(
        picture: Picture,
        info: LayoutInfo,
        props: MutableMap<String, Any?>,
    ) {
        fitOf(picture.scale)?.let { props["fit"] = it }
        val painter = picture.painter ?: return
        if (tree.limited) return
        val vector = ComposeInternals.vector(painter) ?: return
        drawnPainters.add(painter)
        val paths =
            vectors.getOrPut(painter) { DrawRecorder.paths(vector, info.density, info.layoutDirection, state.longestDrawing) } ?: return
        val map = LinkedHashMap<String, Any?>()
        map["width"] = number(vector.width)
        map["height"] = number(vector.height)
        // The modifier's tint wins over the picture's own. Only a tint is recorded, no other color filter.
        val tint = (picture.filter ?: vector.tint) as? BlendModeColorFilter
        if (tint != null && tint.blendMode == BlendMode.SrcIn) map["tint"] = hex(tint.color)
        map["children"] =
            if (vector.autoMirror && info.layoutDirection == LayoutDirection.Rtl) {
                listOf(linkedMapOf("type" to "group", "transform" to listOf(-1, 0, 0, 1, number(vector.width), 0), "children" to paths))
            } else {
                paths
            }
        props["vector"] = map
    }

    /**
     * What an image says of its picture, and its type: `image`, or `placeholder` when
     * `transformImageUrlFn` kept its address back (specs/api/privacy.md, "Image URLs"). An image
     * with an address is recorded by it, and not by its paths.
     */
    fun imageInto(
        picture: Picture?,
        address: String?,
        identifier: String?,
        info: LayoutInfo,
        props: MutableMap<String, Any?>,
    ): String {
        if (address == null) {
            if (picture != null) pictureInto(picture, info, props)
            return "image"
        }
        val url = privacy.imageUrl(address, identifier)
        if (url == null) {
            // The function kept the address back: a placeholder, and nothing about the image.
            props["label"] = "image"
            return "placeholder"
        }
        fitOf(picture?.scale)?.let { props["fit"] = it }
        props["src"] = url
        return "image"
    }
}

private fun fitOf(scale: ContentScale?): String? =
    when (scale) {
        ContentScale.Crop, ContentScale.FillWidth, ContentScale.FillHeight -> "cover"
        ContentScale.FillBounds -> "fill"
        else -> null
    }

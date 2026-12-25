package io.rrmobile.kmp.compose.internal.boxes

import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.platform.InspectableValue
import io.rrmobile.kmp.compose.ImageAddressSources
import io.rrmobile.kmp.internal.Privacy

/** The address of a picture and how it fits, as a modifier of an image library says them. */
internal class ImageAddress(
    val address: String,
    val scale: ContentScale?,
)

/**
 * The address that a module of the SDK's finds in what one of the node's modifiers says about
 * itself, such as the request of an image library's own modifier (feature spec 013, rules 59,
 * 60 and 64). Only a modifier whose name a source asked for is read, so a node costs nothing
 * where no module was installed.
 */
internal fun sourcedAddress(modifiers: List<ModifierInfo>): ImageAddress? {
    val sources = ImageAddressSources.all
    if (sources.isEmpty()) return null
    for (entry in modifiers) {
        val described = entry.modifier as? InspectableValue ?: continue
        val name =
            try {
                described.nameFallback
            } catch (_: Throwable) {
                null
            } ?: continue
        var values: Map<String, Any?>? = null
        for (source in sources) {
            if (name !in source.modifierNames) continue
            val read = values ?: valuesOf(described).also { values = it }
            val found =
                try {
                    source.addressOf(name, read)
                } catch (_: Throwable) {
                    // A library's release that says something else gives no address (rule 65).
                    null
                }
            if (found != null && Privacy.isNetworkAddress(found)) return ImageAddress(found, read["contentScale"] as? ContentScale)
        }
    }
    return null
}

internal fun valuesOf(described: InspectableValue): Map<String, Any?> {
    val values = HashMap<String, Any?>()
    try {
        for (element in described.inspectableElements) values[element.name] = element.value
    } catch (_: Throwable) {
        // A modifier that cannot say what it is: its values are left out.
    }
    return values
}

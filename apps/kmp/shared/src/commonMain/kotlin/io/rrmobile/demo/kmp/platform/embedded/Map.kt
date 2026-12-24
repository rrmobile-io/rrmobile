package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget

/** One pin on the map. */
data class MapPin(
    val id: String,
    val title: String,
    val snippet: String,
    val latitude: Double,
    val longitude: Double,
)

enum class MapSupport {
    /** The target has a map and can show it. */
    Shown,

    /** Android only: the build has no Google Maps key, so a notice stands in for the map. */
    NoKey,

    /** The target has no map. */
    NotOnTarget,
}

/** Whether [PlatformMap] can be shown here. */
@Composable
expect fun mapSupport(): MapSupport

/** What the target calls its map, for a row's title. */
val mapName: String = when (currentTarget) {
    Target.Android -> "Google Maps"
    Target.Ios -> "Apple Maps"
    else -> "A map"
}

/**
 * The target's own map with [pins] on it: Google Maps on Android, an MKMapView on iOS. It starts
 * on the middle of the pins. When [selectedId] changes it moves to that pin, and a tap on a pin
 * calls [onSelect].
 *
 * @param bottomPadding how much of the map's bottom something else covers, such as a sheet
 */
@Composable
expect fun PlatformMap(
    pins: List<MapPin>,
    modifier: Modifier = Modifier,
    selectedId: String? = null,
    bottomPadding: Dp = 0.dp,
    onSelect: (String) -> Unit = {},
)

/**
 * The address that shows a pin in the target's maps app: a `geo:` link on Android, Apple Maps on
 * iOS, and OpenStreetMap in a browser elsewhere.
 */
fun mapLink(pin: MapPin): String {
    val point = "${pin.latitude},${pin.longitude}"
    return when (currentTarget) {
        Target.Android -> "geo:$point?q=$point(${percentEncode(pin.title)})"
        Target.Ios -> "https://maps.apple.com/?ll=$point&q=${percentEncode(pin.title)}"
        else -> "https://www.openstreetmap.org/?mlat=${pin.latitude}&mlon=${pin.longitude}#map=16/${pin.latitude}/${pin.longitude}"
    }
}

/** [text] as one part of a URL: everything but letters, digits and `-._~` becomes `%XX`. */
private fun percentEncode(text: String): String = buildString {
    for (byte in text.encodeToByteArray()) {
        val char = byte.toInt().toChar()
        if (char in 'a'..'z' || char in 'A'..'Z' || char in '0'..'9' || char in "-._~") {
            append(char)
        } else {
            append('%')
            append((byte.toInt() and 0xFF).toString(16).uppercase().padStart(2, '0'))
        }
    }
}

/** Stands where the map would be on a target without one. */
@Composable
fun MapNotice(modifier: Modifier = Modifier) {
    TargetNotice(what = "A map", why = "is Google Maps on Android and Apple Maps on iOS, and this target has neither", modifier = modifier)
}

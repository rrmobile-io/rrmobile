package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.Dp

/** The web app has no map. */
@Composable
actual fun mapSupport(): MapSupport = MapSupport.NotOnTarget

@Composable
actual fun PlatformMap(
    pins: List<MapPin>,
    modifier: Modifier,
    selectedId: String?,
    bottomPadding: Dp,
    onSelect: (String) -> Unit,
) {
}

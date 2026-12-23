package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

/** Desktop has no player. Callers ask [videoOnTarget] first and show a notice. */
@Composable
actual fun PlatformVideo(state: VideoState, modifier: Modifier, ownLayer: Boolean) {
}

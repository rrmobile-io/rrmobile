package io.rrmobile.demo.kmp.platform

import androidx.compose.runtime.Composable

/**
 * Takes the system's back while [enabled]: the back button or gesture on Android, and what
 * Compose Multiplatform takes for back on the other targets, such as the swipe from the edge on
 * iOS and the Escape key on desktop. The innermost enabled handler gets it. On Android this is
 * the activity's own BackHandler.
 */
@Composable
expect fun BackHandler(enabled: Boolean = true, onBack: () -> Unit)

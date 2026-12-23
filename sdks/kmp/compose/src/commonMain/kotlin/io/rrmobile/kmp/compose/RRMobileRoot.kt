package io.rrmobile.kmp.compose

import androidx.compose.runtime.Composable

/**
 * Put this once around the app's content:
 *
 * ```kotlin
 * RRMobileRoot { App() }
 * ```
 *
 * It lays out and draws nothing of its own. On iOS, the desktop and the web, the reader finds
 * the screen through it. On Android it does nothing: the Android SDK reads the screen there.
 * (specs/platforms/kmp.md, "How a screen is read", rule 5.)
 */
@Composable
public expect fun RRMobileRoot(content: @Composable () -> Unit)

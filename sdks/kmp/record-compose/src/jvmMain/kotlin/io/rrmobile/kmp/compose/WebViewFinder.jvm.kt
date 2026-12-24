package io.rrmobile.kmp.compose

import androidx.compose.runtime.Composable

/** The desktop has no web view in Compose Multiplatform: a Swing component is a placeholder. */
@Composable
internal actual fun rememberWebViewFinder(): WebViewFinder? = null

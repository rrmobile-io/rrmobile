package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

/** Desktop has no web view. Callers ask [webViewOnTarget] first; this is what shows if one does not. */
@Composable
actual fun PlatformWebView(content: WebContent, modifier: Modifier, state: WebViewState?, loadFirstPage: Boolean) {
    WebViewNotice(modifier)
}

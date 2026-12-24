package io.rrmobile.demo.kmp.sdk

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import io.rrmobile.kmp.WebViewOptions
import io.rrmobile.kmp.compose.RRWebView

/**
 * The SDK's wrapper for a web view, under the name the screens use. The pages of the web view
 * that [content] shows are recorded while they are of one of the [origins]. [onReady] says when
 * the SDK has the web view: the first page is loaded there, so that it is recorded from its
 * start. On the desktop and the web the wrapper only shows its content.
 */
@Composable
fun RecordedWebView(
    origins: Set<String>,
    modifier: Modifier = Modifier,
    onReady: () -> Unit = {},
    content: @Composable () -> Unit,
) {
    RRWebView(options = WebViewOptions(allowedOrigins = origins), modifier = modifier, onReady = onReady, content = content)
}

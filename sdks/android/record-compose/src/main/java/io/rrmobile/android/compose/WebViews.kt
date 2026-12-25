package io.rrmobile.android.compose

import android.content.Context
import android.webkit.WebView
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.AndroidView
import io.rrmobile.android.RRMobile
import io.rrmobile.android.WebViewOptions
import io.rrmobile.android.internal.RRMobileInternalApi
import io.rrmobile.android.internal.stopWebView

/**
 * Shows a [WebView] through [AndroidView] and records its pages, as [RRMobile.recordWebView]
 * does. [options] are read when the web view is created. [factory] creates and sets up the web
 * view, and [onCreated] is called once right after its pages are recorded: load the first page
 * there. [update] is called after every recomposition. [onRelease] is called when the web view
 * leaves the composition, after the recording of its pages stopped.
 */
@OptIn(RRMobileInternalApi::class)
@Composable
public fun RecordedWebView(
    options: WebViewOptions,
    modifier: Modifier = Modifier,
    factory: (Context) -> WebView = { WebView(it) },
    onCreated: (WebView) -> Unit = {},
    onRelease: (WebView) -> Unit = { it.destroy() },
    update: (WebView) -> Unit = {},
) {
    AndroidView(
        factory = { context ->
            val webView = factory(context)
            RRMobile.recordWebView(webView, options)
            onCreated(webView)
            webView
        },
        modifier = modifier,
        onRelease = { webView ->
            stopWebView(webView)
            onRelease(webView)
        },
        update = update,
    )
}

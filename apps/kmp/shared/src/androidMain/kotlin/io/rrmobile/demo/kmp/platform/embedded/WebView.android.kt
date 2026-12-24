package io.rrmobile.demo.kmp.platform.embedded

import android.graphics.Color
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.AndroidView
import java.io.ByteArrayInputStream

@Composable
actual fun PlatformWebView(content: WebContent, modifier: Modifier, state: WebViewState?, loadFirstPage: Boolean) {
    // A new WebView when the content changes, for example when the theme flips and the bundled
    // page is wanted in the other colors.
    key(content) {
        AndroidView(
            factory = { context ->
                WebView(context).apply {
                    webViewClient = Client(content as? WebContent.Pages, state)
                    when (content) {
                        is WebContent.Site -> {
                            // The site's own script adds part of the page, and links open in
                            // this WebView, not in the browser, because it has a client.
                            settings.javaScriptEnabled = true
                            if (loadFirstPage) loadUrl(content.url)
                        }
                        is WebContent.Pages -> {
                            settings.javaScriptEnabled = content.javaScript
                            // The page paints its own background, in the app's theme.
                            setBackgroundColor(Color.TRANSPARENT)
                            loadUrl(BundledPages.PAGE_ORIGIN + BundledPages.path(content.entry, content.dark))
                        }
                    }
                    state?.onGoBack = { goBack() }
                    state?.onLoad = { loadUrl(it) }
                }
            },
            onRelease = {
                state?.onGoBack = null
                state?.onLoad = null
                state?.canGoBack = false
                it.destroy()
            },
            modifier = modifier,
        )
    }
}

/**
 * Answers the two origins of the bundled pages from [pages], so nothing goes to the network for
 * them, and tells [state] when there is a page to go back to.
 */
private class Client(private val pages: WebContent.Pages?, private val state: WebViewState?) : WebViewClient() {
    override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
        val url = request.url
        if (pages == null || url.scheme != "https" || url.host !in BundledHosts) return null
        val html = BundledPages.fileOf(url.path.orEmpty())?.let(pages.html::get)
            ?: return WebResourceResponse("text/plain", "utf-8", 404, "Not Found", emptyMap(), ByteArrayInputStream(ByteArray(0)))
        return WebResourceResponse("text/html", "utf-8", html.byteInputStream())
    }

    override fun doUpdateVisitedHistory(view: WebView, url: String?, isReload: Boolean) {
        state?.canGoBack = view.canGoBack()
    }
}

private val BundledHosts = setOf(BundledPages.PAGE_ORIGIN, BundledPages.FRAME_ORIGIN).map { it.removePrefix("https://") }

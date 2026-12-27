package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.UIKitView
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.readValue
import platform.CoreGraphics.CGRectZero
import platform.Foundation.NSURL
import platform.Foundation.NSURLRequest
import platform.UIKit.UIColor
import platform.WebKit.WKNavigation
import platform.WebKit.WKNavigationDelegateProtocol
import platform.WebKit.WKWebView
import platform.WebKit.WKWebViewConfiguration
import platform.darwin.NSObject

@OptIn(ExperimentalForeignApi::class)
@Composable
actual fun PlatformWebView(content: WebContent, modifier: Modifier, state: WebViewState?, loadFirstPage: Boolean) {
    // A new web view when the content changes, for example when the theme flips.
    key(content) {
        // The web view does not hold on to its delegate, so it is kept here.
        val history = remember { HistoryWatcher(state) }
        UIKitView(
            factory = {
                val configuration = WKWebViewConfiguration()
                if (content is WebContent.Pages) {
                    configuration.defaultWebpagePreferences.allowsContentJavaScript = content.javaScript
                }
                WKWebView(frame = CGRectZero.readValue(), configuration = configuration).apply {
                    navigationDelegate = history
                    when (content) {
                        // The SDK's wrapper around this composable finds the web view and hands it
                        // over (catalog row PLC-10), so nothing here names the SDK.
                        is WebContent.Site -> if (loadFirstPage) open(content.url)
                        is WebContent.Pages -> {
                            // The page paints its own background, in the app's theme.
                            opaque = false
                            backgroundColor = UIColor.clearColor
                            if (loadFirstPage) open(content)
                        }
                    }
                    state?.onGoBack = { goBack() }
                    state?.onLoad = { address ->
                        if (content is WebContent.Pages) open(content) else open(address)
                    }
                }
            },
            modifier = modifier,
            onRelease = {
                state?.onGoBack = null
                state?.onLoad = null
                state?.canGoBack = false
                it.navigationDelegate = null
            },
        )
    }
}

/**
 * Shows a bundled page at the https address it has on Android, whose origin a recording can list. A
 * WKWebView cannot answer that address itself, so the page is given as text, with its frame inside it.
 */
private fun WKWebView.open(pages: WebContent.Pages) {
    var html = pages.html[pages.entry] ?: return
    for ((name, frame) in pages.html) {
        val address = BundledPages.FRAME_ORIGIN + BundledPages.path(name, pages.dark)
        html = html.replace("src=\"$address\"", "srcdoc=\"${frame.replace("&", "&amp;").replace("\"", "&quot;")}\"")
    }
    loadHTMLString(html, baseURL = NSURL.URLWithString(pages.address))
}

private fun WKWebView.open(address: String) {
    val url = NSURL.URLWithString(address) ?: return
    loadRequest(NSURLRequest.requestWithURL(url))
}

/** Tells [state] when the web view has a page to go back to. */
private class HistoryWatcher(private val state: WebViewState?) : NSObject(), WKNavigationDelegateProtocol {
    override fun webView(webView: WKWebView, didCommitNavigation: WKNavigation?) {
        state?.canGoBack = webView.canGoBack
    }
}

package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.UIKitView
import kotlinx.cinterop.BetaInteropApi
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.ObjCSignatureOverride
import kotlinx.cinterop.readValue
import platform.CoreGraphics.CGRectZero
import platform.Foundation.NSError
import platform.Foundation.NSString
import platform.Foundation.NSURL
import platform.Foundation.NSURLErrorDomain
import platform.Foundation.NSURLErrorFileDoesNotExist
import platform.Foundation.NSURLRequest
import platform.Foundation.NSURLResponse
import platform.Foundation.NSUTF8StringEncoding
import platform.Foundation.create
import platform.Foundation.dataUsingEncoding
import platform.UIKit.UIColor
import platform.WebKit.WKNavigation
import platform.WebKit.WKNavigationDelegateProtocol
import platform.WebKit.WKURLSchemeHandlerProtocol
import platform.WebKit.WKURLSchemeTaskProtocol
import platform.WebKit.WKWebView
import platform.WebKit.WKWebViewConfiguration
import platform.darwin.NSObject

// A WKWebView cannot answer https addresses itself, so on iOS the bundled pages come from a
// scheme of the app's own, with one host for the page and one for its frame: two origins, as on
// Android.
private const val PAGES_SCHEME = "rrmobile-pages"
private const val PAGE_ORIGIN = "$PAGES_SCHEME://page"
private const val FRAME_ORIGIN = "$PAGES_SCHEME://frame"

@OptIn(ExperimentalForeignApi::class)
@Composable
actual fun PlatformWebView(content: WebContent, modifier: Modifier, state: WebViewState?, loadFirstPage: Boolean) {
    // A new web view when the content changes, for example when the theme flips.
    key(content) {
        // The web view does not hold on to its delegate or, once it is gone, its handler, so
        // both are kept here.
        val pages = remember { (content as? WebContent.Pages)?.let(::BundledPagesHandler) }
        val history = remember { HistoryWatcher(state) }
        UIKitView(
            factory = {
                val configuration = WKWebViewConfiguration()
                if (content is WebContent.Pages) {
                    configuration.setURLSchemeHandler(pages, forURLScheme = PAGES_SCHEME)
                    configuration.defaultWebpagePreferences.allowsContentJavaScript = content.javaScript
                }
                WKWebView(frame = CGRectZero.readValue(), configuration = configuration).apply {
                    navigationDelegate = history
                    when (content) {
                        // The SDK's wrapper around this composable finds the web view and hands it
                        // over (catalog row PLC-10), so nothing here names the SDK.
                        is WebContent.Site -> if (loadFirstPage) open(content.url)
                        is WebContent.Pages -> {
                            // The page paints its own background, in the app's theme. The bundled
                            // pages have a scheme of the app's own, which is no origin a recording
                            // can list: on iOS they are not recorded, and the replay shows a
                            // placeholder for the web view.
                            opaque = false
                            backgroundColor = UIColor.clearColor
                            if (loadFirstPage) open(onIos(content.address))
                        }
                    }
                    state?.onGoBack = { goBack() }
                    state?.onLoad = { open(onIos(it)) }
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

/** A bundled page is asked for by its Android address. Here it has this scheme's. */
private fun onIos(address: String): String = address.replace(BundledPages.PAGE_ORIGIN, PAGE_ORIGIN)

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

/** Answers the addresses of [PAGES_SCHEME] from the bundled pages. */
@OptIn(ExperimentalForeignApi::class, BetaInteropApi::class)
private class BundledPagesHandler(private val pages: WebContent.Pages) : NSObject(), WKURLSchemeHandlerProtocol {
    @ObjCSignatureOverride
    override fun webView(webView: WKWebView, startURLSchemeTask: WKURLSchemeTaskProtocol) {
        val url = startURLSchemeTask.request.URL
        val html = url?.path?.let(BundledPages::fileOf)?.let(pages.html::get)
        // The page names its frame by the Android origin. Here the frame has this scheme's.
        val data = html?.replace(BundledPages.FRAME_ORIGIN, FRAME_ORIGIN)
            ?.let { NSString.create(string = it).dataUsingEncoding(NSUTF8StringEncoding) }
        if (url == null || data == null) {
            startURLSchemeTask.didFailWithError(NSError.errorWithDomain(NSURLErrorDomain, NSURLErrorFileDoesNotExist, null))
            return
        }
        startURLSchemeTask.didReceiveResponse(
            NSURLResponse(uRL = url, MIMEType = "text/html", expectedContentLength = data.length.toLong(), textEncodingName = "utf-8"),
        )
        startURLSchemeTask.didReceiveData(data)
        startURLSchemeTask.didFinish()
    }

    @ObjCSignatureOverride
    override fun webView(webView: WKWebView, stopURLSchemeTask: WKURLSchemeTaskProtocol) {
        // Every answer is given at once, so there is never one to stop.
    }
}

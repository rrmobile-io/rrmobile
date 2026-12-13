package com.example.rrmobile

import android.content.Context
import android.util.AttributeSet
import android.webkit.WebView
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.AndroidView
import com.example.rrmobile.internal.WebViewRegistry

/**
 * Options for [RRMobile.recordWebView]. The contract is in specs/api/web-views.md, and the rules in
 * specs/features/004-web-views.md.
 */
class WebViewOptions @JvmOverloads constructor(
    /**
     * The origins whose pages and frames are recorded, such as `https://shop.example.com`. A host
     * that starts with `*.` matches its subdomains. Must not be empty, and must not hold `*` alone.
     */
    val allowedOrigins: Set<String>,
    /**
     * Where the page loads rrweb's record build. Null for the default, [DEFAULT_SCRIPT_URL].
     * Set together with [scriptIntegrity].
     */
    val scriptUrl: String? = null,
    /** The integrity hash of the script at [scriptUrl], such as `sha384-…`. Null for the default script's. */
    val scriptIntegrity: String? = null,
    /** Keep `data:` URLs in the page's events. They can hold image data that the page carries. */
    val keepDataUrls: Boolean = false,
) {
    companion object {
        /** rrweb's record build of the release in specs/api/rrweb-parity.md, from rrweb's CDN. */
        const val DEFAULT_SCRIPT_URL = "https://cdn.rrweb.com/record/2.4.0/dist/record.umd.min.cjs"

        /** The integrity hash of [DEFAULT_SCRIPT_URL]. */
        const val DEFAULT_SCRIPT_INTEGRITY = "sha384-LaXBXuovyBHuI5m56WHFJ6WM7rWhW8QhUqevk3cH0UWhfQTefP2Ce0opO7KoHoE9"
    }
}

/** Returned by [RRMobile.recordWebView]. [stop] ends the recording of that web view's pages; a second call does nothing. */
class WebViewHandle internal constructor(private val onStop: () -> Unit) {
    fun stop() = onStop()
}

/**
 * A [WebView] that records its own pages, as [RRMobile.recordWebView] does. It stops when it is
 * destroyed. It is open, so an app can extend it. Create it on the main thread, before it loads
 * the first page to record.
 */
open class RRWebView @JvmOverloads constructor(
    context: Context,
    options: WebViewOptions,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0,
) : WebView(context, attrs, defStyleAttr) {
    private val recording: WebViewHandle = RRMobile.recordWebView(this, options)

    override fun destroy() {
        recording.stop()
        super.destroy()
    }
}

/**
 * Shows a [WebView] through [AndroidView] and records its pages, as [RRMobile.recordWebView]
 * does. [options] are read when the web view is created. [factory] creates and sets up the web
 * view, and [onCreated] is called once right after its pages are recorded: load the first page
 * there. [update] is called after every recomposition. [onRelease] is called when the web view
 * leaves the composition, after the recording of its pages stopped.
 */
@Composable
fun RecordedWebView(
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
            WebViewRegistry.stop(webView)
            onRelease(webView)
        },
        update = update,
    )
}

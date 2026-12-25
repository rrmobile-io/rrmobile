package io.rrmobile.android

import android.content.Context
import android.util.AttributeSet
import android.webkit.WebView

/**
 * Options for [RRMobile.recordWebView]. The contract is in specs/api/web-views.md, and the rules in
 * specs/features/004-web-views.md.
 */
public class WebViewOptions
    @JvmOverloads
    constructor(
        /**
         * The origins whose pages and frames are recorded, such as `https://shop.example.com`. A host
         * that starts with `*.` matches its subdomains. Must not be empty, and must not hold `*` alone.
         */
        public val allowedOrigins: Set<String>,
        /**
         * Where the page loads rrweb's record build. Null for the default, [DEFAULT_SCRIPT_URL].
         * Set together with [scriptIntegrity].
         */
        public val scriptUrl: String? = null,
        /** The integrity hash of the script at [scriptUrl], such as `sha384-…`. Null for the default script's. */
        public val scriptIntegrity: String? = null,
        /** Keep `data:` URLs in the page's events. They can hold image data that the page carries. */
        public val keepDataUrls: Boolean = false,
    ) {
        public companion object {
            /** rrweb's record build of the release in specs/api/rrweb-parity.md, from rrweb's CDN. */
            public const val DEFAULT_SCRIPT_URL: String = "https://cdn.rrweb.com/record/2.4.0/dist/record.umd.min.cjs"

            /** The integrity hash of [DEFAULT_SCRIPT_URL]. */
            public const val DEFAULT_SCRIPT_INTEGRITY: String = "sha384-LaXBXuovyBHuI5m56WHFJ6WM7rWhW8QhUqevk3cH0UWhfQTefP2Ce0opO7KoHoE9"
        }
    }

/** Returned by [RRMobile.recordWebView]. [stop] ends the recording of that web view's pages; a second call does nothing. */
public class WebViewHandle internal constructor(
    private val onStop: () -> Unit,
) {
    public fun stop(): Unit = onStop()
}

/**
 * A [WebView] that records its own pages, as [RRMobile.recordWebView] does. It stops when it is
 * destroyed. It is open, so an app can extend it. Create it on the main thread, before it loads
 * the first page to record.
 */
public open class RRWebView
    @JvmOverloads
    constructor(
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

package io.rrmobile.android

import android.content.Context
import android.util.AttributeSet
import android.webkit.WebView

/**
 * Options for [RRMobile.recordWebView]. The contract is in specs/api/web-views.md, and the rules in
 * specs/features/004-web-views.md.
 */
public class WebViewOptions(
    /**
     * The origins whose pages and frames are recorded, such as `https://shop.example.com`. A host
     * that starts with `*.` matches its subdomains. Must not be empty, and must not hold `*` alone.
     */
    public val allowedOrigins: Set<String>,
) {
    public var scriptUrl: String? = null
        internal set
    public var scriptIntegrity: String? = null
        internal set
    public var keepDataUrls: Boolean = false
        internal set

    /** A copy of these options with some of them changed. */
    public fun copy(block: Builder.() -> Unit): WebViewOptions = Builder(this).apply(block).build()

    private fun duplicate(): WebViewOptions =
        WebViewOptions(allowedOrigins).also {
            it.scriptUrl = scriptUrl
            it.scriptIntegrity = scriptIntegrity
            it.keepDataUrls = keepDataUrls
        }

    /** Sets the options. An option can be set here and not read. */
    @OptionsBuilder
    public class Builder internal constructor(
        from: WebViewOptions,
    ) {
        private val options = from.duplicate()

        /** Starts with the default of every option. */
        public constructor(allowedOrigins: Set<String>) : this(WebViewOptions(allowedOrigins))

        /**
         * Where the page loads rrweb's record build. Null for the default, [DEFAULT_SCRIPT_URL].
         * Set together with [scriptIntegrity].
         */
        public var scriptUrl: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.scriptUrl
            set(value) {
                options.scriptUrl = value
            }

        /** The integrity hash of the script at [scriptUrl], such as `sha384-…`. Null for the default script's. */
        public var scriptIntegrity: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.scriptIntegrity
            set(value) {
                options.scriptIntegrity = value
            }

        /** Keep `data:` URLs in the page's events. They can hold image data that the page carries. */
        public var keepDataUrls: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.keepDataUrls
            set(value) {
                options.keepDataUrls = value
            }

        public fun build(): WebViewOptions = options.duplicate()
    }

    public companion object {
        /** rrweb's record build of the release in specs/api/rrweb-parity.md, from rrweb's CDN. */
        public const val DEFAULT_SCRIPT_URL: String = "https://cdn.rrweb.com/record/2.4.0/dist/record.umd.min.cjs"

        /** The integrity hash of [DEFAULT_SCRIPT_URL]. */
        public const val DEFAULT_SCRIPT_INTEGRITY: String = "sha384-LaXBXuovyBHuI5m56WHFJ6WM7rWhW8QhUqevk3cH0UWhfQTefP2Ce0opO7KoHoE9"
    }
}

/** [WebViewOptions] with the options that [block] sets. */
@JvmSynthetic
public fun WebViewOptions(
    allowedOrigins: Set<String>,
    block: WebViewOptions.Builder.() -> Unit,
): WebViewOptions = WebViewOptions.Builder(allowedOrigins).apply(block).build()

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

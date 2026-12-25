package io.rrmobile.kmp

/**
 * How a web view is recorded (specs/api/web-views.md). `recordWebView` is declared for Android
 * and iOS, with the web view of each (specs/platforms/kmp.md, "Web views").
 */
public class WebViewOptions(
    /** The origins whose pages are recorded, such as `https://help.example.com`. */
    public val allowedOrigins: Set<String>,
    /** Where rrweb's recording script is loaded from. `null` is the native SDK's own address. */
    public val scriptUrl: String? = null,
    public val scriptIntegrity: String? = null,
    public val keepDataUrls: Boolean = false,
)

/** Ends the recording of one web view. */
public class WebViewHandle
    @RRMobileInternalApi
    constructor(
        private val onStop: () -> Unit,
    ) {
        public fun stop() {
            onStop()
        }
    }

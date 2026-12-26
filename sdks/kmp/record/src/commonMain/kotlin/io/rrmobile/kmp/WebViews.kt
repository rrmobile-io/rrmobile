package io.rrmobile.kmp

import kotlin.jvm.JvmSynthetic

/**
 * How a web view is recorded (specs/api/web-views.md). `recordWebView` is declared for Android
 * and iOS, with the web view of each (specs/platforms/kmp.md, "Web views").
 */
public class WebViewOptions(
    /** The origins whose pages are recorded, such as `https://help.example.com`. */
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

        /** Where rrweb's recording script is loaded from. `null` is the native SDK's own address. */
        public var scriptUrl: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.scriptUrl
            set(value) {
                options.scriptUrl = value
            }

        public var scriptIntegrity: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.scriptIntegrity
            set(value) {
                options.scriptIntegrity = value
            }

        public var keepDataUrls: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.keepDataUrls
            set(value) {
                options.keepDataUrls = value
            }

        public fun build(): WebViewOptions = options.duplicate()
    }
}

/** [WebViewOptions] with the options that [block] sets. */
@JvmSynthetic
public fun WebViewOptions(
    allowedOrigins: Set<String>,
    block: WebViewOptions.Builder.() -> Unit,
): WebViewOptions = WebViewOptions.Builder(allowedOrigins).apply(block).build()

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

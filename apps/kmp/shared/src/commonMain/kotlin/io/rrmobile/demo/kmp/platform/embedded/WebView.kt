package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.platform.logWarning
import io.rrmobile.demo.kmp.resources.Res

/** What a web view shows. */
sealed interface WebContent {
    /** A website, loaded from the network. */
    data class Site(val url: String) : WebContent

    /**
     * Pages bundled with the app, already read and with the theme filled in. [entry] is the file
     * the web view shows; [html] holds it and every other page it asks for, by file name.
     */
    data class Pages(
        val entry: String,
        val html: Map<String, String>,
        val dark: Boolean,
        val javaScript: Boolean,
    ) : WebContent {
        /** Where [entry] is, for [WebViewState.load]. */
        val address: String get() = BundledPages.PAGE_ORIGIN + BundledPages.path(entry, dark)
    }
}

/** What the screen around a web view may ask of it, and what it is told. */
@Stable
class WebViewState {
    /** True when the web view has an earlier page to go back to. A frame in a browser never says. */
    var canGoBack by mutableStateOf(false)
        internal set

    internal var onGoBack: (() -> Unit)? = null

    /** Set by the target's web view once it is made. An address asked for before that is opened then. */
    internal var onLoad: ((String) -> Unit)? = null
        set(value) {
            field = value
            val waiting = asked
            if (value != null && waiting != null) {
                asked = null
                value(waiting)
            }
        }

    private var asked: String? = null

    fun goBack() {
        onGoBack?.invoke()
    }

    /** Leaves the page the web view is on and opens [url]. */
    fun load(url: String) {
        val open = onLoad
        if (open == null) asked = url else open(url)
    }
}

/** False where the target has no web view to show: Compose for desktop brings no browser engine. */
val webViewOnTarget: Boolean = currentTarget != Target.Desktop

/** What the target calls its web view, for a row's title. */
val webViewName: String = when (currentTarget) {
    Target.Android -> "WebView"
    Target.Ios -> "WKWebView"
    Target.Web -> "An <iframe> element"
    Target.Desktop -> "A web view"
}

/**
 * The target's own web view: a WebView on Android, a WKWebView on iOS, an `<iframe>` in a
 * browser. A plain web view: the SDK's `RRWebView` around it records its pages (sdk/WebViews.kt).
 * [content] is read when the web view is made, and a new one is made when it changes. With
 * [loadFirstPage] false the first page is not opened until [WebViewState.load] asks for it, so that
 * the SDK can be handed the web view before its first page loads.
 */
@Composable
expect fun PlatformWebView(
    content: WebContent,
    modifier: Modifier = Modifier,
    state: WebViewState? = null,
    loadFirstPage: Boolean = true,
)

/**
 * The bundled pages of PLC-03 and of the shop's size guide, which are Compose resources in
 * `files/`. On Android they are served from two https origins, as apps/android serves them with
 * WebViewAssetLoader: a `file:` page has no origin an app could list for the SDK. A page is asked
 * for as `/pages/<theme>/<file>`, where theme is `light` or `dark`. The other targets keep the
 * paths and change the origins to what their web view can serve.
 */
object BundledPages {
    const val PAGE_ORIGIN = "https://appassets.androidplatform.net"

    /** The origin of the frame inside catalog_page.html, which names it in full. */
    const val FRAME_ORIGIN = "https://frame.appassets.androidplatform.net"

    fun path(name: String, dark: Boolean): String = "/pages/${theme(dark)}/$name"

    /** The file a path such as `/pages/dark/catalog_page.html` asks for, or null for any other path. */
    fun fileOf(path: String): String? {
        val parts = path.removePrefix("/").split('/')
        if (parts.size != 3 || parts[0] != "pages" || (parts[1] != "light" && parts[1] != "dark")) return null
        return parts[2].takeIf { it.isNotEmpty() }
    }

    fun theme(dark: Boolean): String = if (dark) "dark" else "light"
}

/**
 * Reads the bundled page [entry] and the [others] it asks for, and fills in the theme. Null
 * until they are read.
 */
@Composable
fun rememberBundledPages(entry: String, dark: Boolean, javaScript: Boolean, vararg others: String): WebContent.Pages? {
    val pages by produceState<WebContent.Pages?>(initialValue = null, entry, dark, javaScript) {
        value = try {
            val html = (listOf(entry) + others).associateWith { name ->
                Res.readBytes("files/$name").decodeToString().replace("{{theme}}", BundledPages.theme(dark))
            }
            WebContent.Pages(entry = entry, html = html, dark = dark, javaScript = javaScript)
        } catch (e: Exception) {
            logWarning("BundledPages", "Could not read $entry: ${e.message}")
            null
        }
    }
    return pages
}

/** Stands where the web view would be on a target without one. */
@Composable
fun WebViewNotice(modifier: Modifier = Modifier) {
    TargetNotice(what = "A web view", why = "needs a browser engine, and Compose for desktop brings none", modifier = modifier)
}

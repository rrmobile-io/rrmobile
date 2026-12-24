package io.rrmobile.demo.kmp.platform.embedded

import androidx.compose.runtime.Composable
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.viewinterop.HtmlElementView
import kotlin.js.ExperimentalWasmJsInterop
import kotlinx.browser.document
import org.w3c.dom.HTMLIFrameElement

@Composable
actual fun PlatformWebView(content: WebContent, modifier: Modifier, state: WebViewState?, loadFirstPage: Boolean) {
    // A new frame when the content changes, for example when the theme flips.
    key(content) {
        HtmlElementView(
            factory = {
                (document.createElement("iframe") as HTMLIFrameElement).apply {
                    style.border = "none"
                    when (content) {
                        is WebContent.Site -> {
                            if (loadFirstPage) src = content.url
                            // Setting the address again loads the site again. What the site's
                            // history holds is hidden from the page around a frame, so there is
                            // no going back to offer.
                            state?.onLoad = { src = it }
                        }
                        is WebContent.Pages -> {
                            // Without scripts when the page needs none, as on the other targets.
                            if (!content.javaScript) setAttribute("sandbox", "")
                            srcdoc = content.entryWithFramesInline()
                        }
                    }
                }
            },
            modifier = modifier,
            onRelease = {
                state?.onLoad = null
            },
        )
    }
}

/**
 * The entry page with the address of every other bundled page replaced by a `data:` address that
 * holds that page. A browser gives a `data:` frame an origin of its own, so the frame of
 * catalog_page.html is still a frame from a second origin.
 */
private fun WebContent.Pages.entryWithFramesInline(): String {
    var page = html.getValue(entry)
    for ((name, other) in html) {
        if (name == entry) continue
        page = page.replace(
            BundledPages.FRAME_ORIGIN + BundledPages.path(name, dark),
            "data:text/html;charset=utf-8," + encodeUriComponent(other),
        )
    }
    return page
}

@OptIn(ExperimentalWasmJsInterop::class)
private fun encodeUriComponent(text: String): String = js("encodeURIComponent(text)")

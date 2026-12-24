package io.rrmobile.demo.kmp.catalog.unstructured

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.DemoScreen
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.OpenDemoButton
import io.rrmobile.demo.kmp.catalog.components.outlined
import io.rrmobile.demo.kmp.platform.BackHandler
import io.rrmobile.demo.kmp.platform.embedded.PlatformWebView
import io.rrmobile.demo.kmp.platform.embedded.WebContent
import io.rrmobile.demo.kmp.platform.embedded.WebViewNotice
import io.rrmobile.demo.kmp.platform.embedded.WebViewState
import io.rrmobile.demo.kmp.platform.embedded.webViewOnTarget
import io.rrmobile.demo.kmp.sdk.RecordedWebView
import io.rrmobile.demo.kmp.sdk.Recording

private val Website = WebContent.Site(Recording.WEBSITE)

/** The origin whose pages are recorded. A page of any other, such as iana.org, is the web placeholder. */
private val WebsiteOrigins = setOf(Recording.WEBSITE)

/**
 * PLC-10: a real website, https://example.com, loaded from the network, which the SDK records
 * with rrweb. The row shows it in a web view of fixed height inside the section's scrolling
 * column, where the page and the column share the drag. "Open full page" shows it on a screen of
 * its own, [WebsiteScreen], where the page scrolls by itself. Desktop has no web view and shows
 * a notice in both places.
 */
@Composable
internal fun RealWebsite(onOpen: () -> Unit) {
    Element(
        id = "PLC-10",
        title = "A real website",
        note = "${Recording.WEBSITE}, loaded from the network and recorded with rrweb like PLC-03. The " +
            "site's own script adds the translations and the Learn more link. Learn more opens iana.org, " +
            "which the app does not list, so from there the recording shows the web placeholder. The full " +
            "page has the whole screen for the site, and back goes back in the site first.",
    ) {
        if (!webViewOnTarget) {
            WebViewNotice()
            return@Element
        }
        val webView = remember { WebViewState() }
        // The SDK finds the web view inside the wrapper and is told before the first page loads.
        RecordedWebView(
            origins = WebsiteOrigins,
            modifier = Modifier.fillMaxWidth().height(340.dp),
            onReady = { webView.load(Recording.WEBSITE) },
        ) {
            PlatformWebView(
                content = Website,
                state = webView,
                loadFirstPage = false,
                modifier = Modifier
                    .fillMaxSize()
                    .outlined()
                    .testTag("PLC-10-web-view"),
            )
        }
        FlowRow(
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            OpenDemoButton(text = "Open full page", tag = "PLC-10-open", onClick = onOpen)
            OutlinedButton(
                onClick = { webView.load(Recording.WEBSITE) },
                modifier = Modifier.testTag("PLC-10-reload"),
            ) {
                Text(text = "Open example.com again")
            }
        }
    }
}

/** PLC-10 on a screen of its own: the website fills the window below the top bar. */
@Composable
fun WebsiteScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    val webView = remember { WebViewState() }
    // Back goes back in the site first, for example from iana.org to example.com, then leaves.
    // A frame in a browser does not say where it has been, so there back always leaves.
    BackHandler(enabled = webView.canGoBack) { webView.goBack() }
    DemoScreen(title = "example.com", onBack = onBack, onOpenSettings = onOpenSettings) { padding ->
        if (webViewOnTarget) {
            RecordedWebView(
                origins = WebsiteOrigins,
                modifier = Modifier.fillMaxSize().padding(padding),
                onReady = { webView.load(Recording.WEBSITE) },
            ) {
                PlatformWebView(
                    content = Website,
                    state = webView,
                    loadFirstPage = false,
                    modifier = Modifier.fillMaxSize().testTag("PLC-10-page"),
                )
            }
        } else {
            // The row's button is not shown on this target, but a link can still open the screen.
            Box(modifier = Modifier.padding(padding).padding(16.dp)) {
                WebViewNotice()
            }
        }
    }
}

package com.example.rrmobile.compose.catalog.unstructured

import android.content.Context
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import com.example.rrmobile.RecordedWebView
import com.example.rrmobile.compose.catalog.components.DemoScreen
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.OpenDemoButton
import com.example.rrmobile.compose.catalog.components.outlined
import com.example.rrmobile.compose.sdk.Recording

/**
 * PLC-10: a real website, https://example.com, loaded from the network and recorded with rrweb
 * (feature 004). The row shows it in a web view of fixed height inside the section's scrolling
 * column, where the page and the column share the drag. "Open full page" shows it on a screen of
 * its own, [WebsiteScreen], where the page scrolls by itself.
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
        var webView by remember { mutableStateOf<WebView?>(null) }
        RecordedWebView(
            options = Recording.websiteOptions,
            factory = ::websiteWebView,
            onCreated = {
                webView = it
                it.loadUrl(Recording.WEBSITE)
            },
            onRelease = {
                webView = null
                it.destroy()
            },
            modifier = Modifier
                .fillMaxWidth()
                .height(340.dp)
                .outlined()
                .testTag("PLC-10-web-view"),
        )
        FlowRow(
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            OpenDemoButton(text = "Open full page", tag = "PLC-10-open", onClick = onOpen)
            OutlinedButton(
                onClick = { webView?.loadUrl(Recording.WEBSITE) },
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
    var webView by remember { mutableStateOf<WebView?>(null) }
    var canGoBack by remember { mutableStateOf(false) }
    // Back goes back in the site first, for example from iana.org to example.com, then leaves.
    BackHandler(enabled = canGoBack) { webView?.goBack() }
    DemoScreen(title = "example.com", onBack = onBack, onOpenSettings = onOpenSettings) { padding ->
        RecordedWebView(
            options = Recording.websiteOptions,
            factory = { context ->
                websiteWebView(context).apply {
                    webViewClient = object : WebViewClient() {
                        override fun doUpdateVisitedHistory(view: WebView, url: String?, isReload: Boolean) {
                            canGoBack = view.canGoBack()
                        }
                    }
                }
            },
            onCreated = {
                webView = it
                it.loadUrl(Recording.WEBSITE)
            },
            onRelease = {
                webView = null
                it.destroy()
            },
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .testTag("PLC-10-page"),
        )
    }
}

private fun websiteWebView(context: Context): WebView = WebView(context).apply {
    // rrweb runs in the page, so the page needs JavaScript.
    settings.javaScriptEnabled = true
    // Links open in this WebView, not in the browser.
    webViewClient = WebViewClient()
}

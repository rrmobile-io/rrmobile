package io.rrmobile.demo.views.catalog.unstructured

import android.content.Context
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.OnBackPressedCallback
import androidx.core.graphics.ColorUtils
import io.rrmobile.android.RRWebView
import io.rrmobile.demo.R
import io.rrmobile.demo.catalog.unstructured.BundledPages
import io.rrmobile.demo.databinding.ViewsCatPlc03Binding
import io.rrmobile.demo.databinding.ViewsCatPlc10Binding
import io.rrmobile.demo.sdk.Recording
import io.rrmobile.demo.views.catalog.components.DemoScreenFragment
import io.rrmobile.demo.views.ui.themeColor

/** Removes a web view from its frame and frees it. */
private fun WebView.release() {
    (parent as? ViewGroup)?.removeView(this)
    destroy()
}

/**
 * PLC-03: the bundled page of the Compose row, twice. The first is the SDK's RRWebView, which
 * records its pages; the second a plain WebView, which is not recorded. Both get the page from
 * the app's assets through BundledPages, from the origins the SDK is told to record, in the
 * colors of the theme. Nothing is loaded from the network but rrweb's script, which the SDK's
 * own script fetches in the recorded page.
 *
 * It lives as long as the section's view: [release] it in onDestroyView.
 */
internal class BundledPageRow(binding: ViewsCatPlc03Binding) {

    private val recorded: WebView
    private val plain: WebView = binding.plc03Plain

    init {
        val context = binding.root.context
        val dark = ColorUtils.calculateLuminance(context.themeColor(android.R.attr.colorBackground)) < 0.5
        val page = BundledPages.url("catalog_page.html", dark)

        recorded = RRWebView(context, Recording.webViewOptions).apply {
            id = R.id.plc_03_web_view
            // rrweb runs in the page, so the recorded page needs JavaScript.
            settings.javaScriptEnabled = true
            setBackgroundColor(Color.TRANSPARENT)
            webViewClient = BundledPages.client(context)
        }
        binding.plc03Recorded.clipToOutline = true
        binding.plc03Recorded.addView(recorded, ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        recorded.loadUrl(page)

        // The page has no script of its own: without recording, JavaScript stays off.
        plain.settings.javaScriptEnabled = false
        plain.setBackgroundColor(Color.TRANSPARENT)
        plain.webViewClient = BundledPages.client(context)
        (plain.parent as View).clipToOutline = true
        plain.loadUrl(page)
    }

    fun release() {
        recorded.release()
        plain.release()
    }
}

/** A web view for https://www.rrmobile.io: recorded, with JavaScript for rrweb, and links kept in it. */
private fun websiteWebView(context: Context, viewId: Int): WebView =
    RRWebView(context, Recording.websiteOptions).apply {
        id = viewId
        settings.javaScriptEnabled = true
        webViewClient = WebViewClient()
    }

/**
 * PLC-10: https://www.rrmobile.io in a frame of the page. "Open full page" shows it on a screen of
 * its own, [WebsiteScreenFragment].
 */
internal class WebsiteRow(binding: ViewsCatPlc10Binding, onOpen: () -> Unit) {

    private val web: WebView = websiteWebView(binding.root.context, R.id.plc_10_web_view)

    init {
        binding.plc10Frame.clipToOutline = true
        binding.plc10Frame.addView(web, ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        web.loadUrl(Recording.WEBSITE)
        binding.plc10Open.setOnClickListener { onOpen() }
        binding.plc10Reload.setOnClickListener { web.loadUrl(Recording.WEBSITE) }
    }

    fun release() = web.release()
}

/** PLC-10 on a screen of its own: the website fills the window below the top bar. */
class WebsiteScreenFragment : DemoScreenFragment(
    title = "rrmobile.io",
    route = "no-structure/website",
    content = R.layout.views_cat_plc_10_page,
) {
    private var web: WebView? = null

    // Back goes back in the site first, for example from github.com to rrmobile.io, then leaves.
    private val backInSite = object : OnBackPressedCallback(false) {
        override fun handleOnBackPressed() {
            web?.goBack()
        }
    }

    override fun onDemoCreated(content: View, savedInstanceState: Bundle?) {
        val web = websiteWebView(content.context, R.id.plc_10_page).apply {
            webViewClient = object : WebViewClient() {
                override fun doUpdateVisitedHistory(view: WebView, url: String?, isReload: Boolean) {
                    backInSite.isEnabled = view.canGoBack()
                }
            }
        }
        this.web = web
        (content as ViewGroup).addView(web, ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        web.loadUrl(Recording.WEBSITE)
        requireActivity().onBackPressedDispatcher.addCallback(viewLifecycleOwner, backInSite)
    }

    override fun onDestroyView() {
        backInSite.isEnabled = false
        web?.release()
        web = null
        super.onDestroyView()
    }
}

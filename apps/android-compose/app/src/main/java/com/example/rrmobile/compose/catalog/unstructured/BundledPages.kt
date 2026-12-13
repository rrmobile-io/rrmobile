package com.example.rrmobile.compose.catalog.unstructured

import android.content.Context
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.core.net.toUri
import androidx.webkit.WebViewAssetLoader
import com.example.rrmobile.compose.sdk.Recording
import java.io.IOException

/**
 * Serves the bundled pages of PLC-03 from two https origins, with the theme filled in. The SDK
 * records only pages of origins the app lists, and a `file:` page has no origin to list
 * (specs/platforms/android.md#web-views, rule 8). Nothing goes to the network for these
 * addresses: WebViewAssetLoader answers them from the app's assets.
 *
 * A page is asked for as `/pages/<theme>/<file>`, where theme is `light` or `dark`.
 */
internal object BundledPages {
    fun url(name: String, dark: Boolean): String = "${Recording.PAGE_ORIGIN}/pages/${if (dark) "dark" else "light"}/$name"

    fun client(context: Context): WebViewClient {
        val pages = Themed(context.applicationContext)
        val loaders = listOf(Recording.PAGE_ORIGIN, Recording.FRAME_ORIGIN).map { origin ->
            WebViewAssetLoader.Builder()
                .setDomain(origin.toUri().host!!)
                .addPathHandler("/pages/", pages)
                .build()
        }
        return object : WebViewClient() {
            override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? =
                loaders.firstNotNullOfOrNull { it.shouldInterceptRequest(request.url) }
        }
    }

    private class Themed(private val context: Context) : WebViewAssetLoader.PathHandler {
        override fun handle(path: String): WebResourceResponse? {
            val theme = path.substringBefore('/')
            val name = path.substringAfter('/')
            if ((theme != "light" && theme != "dark") || name.isEmpty() || name.contains('/')) return null
            val html = try {
                context.assets.open(name).bufferedReader().use { it.readText() }
            } catch (_: IOException) {
                return null
            }
            return WebResourceResponse("text/html", "utf-8", html.replace("{{theme}}", theme).byteInputStream())
        }
    }
}

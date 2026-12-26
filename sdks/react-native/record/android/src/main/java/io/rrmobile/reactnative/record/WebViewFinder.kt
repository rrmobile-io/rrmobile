package io.rrmobile.reactnative.record

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import com.facebook.react.bridge.ReactContext
import com.facebook.react.uimanager.UIManagerHelper
import io.rrmobile.android.WebViewOptions
import org.json.JSONObject

/**
 * Finds the WebView inside the view of `RRWebView` (specs/platforms/react-native.md, "Web
 * views", rule 3). JavaScript names the view by its React tag as soon as it is mounted, which can
 * be before React Native has made it on the main thread, so the finder looks again on each frame
 * for a while. Main thread only.
 */
internal object WebViewFinder {
    private const val WAIT_MS = 2_000L
    private const val EVERY_MS = 16L
    private val handler = Handler(Looper.getMainLooper())

    /** Calls [found] with the WebView inside the view [tag], or with null when none came in time. */
    fun find(
        context: ReactContext,
        tag: Int,
        found: (WebView?) -> Unit,
    ) {
        val until = SystemClock.uptimeMillis() + WAIT_MS

        fun look() {
            val webView = webViewIn(resolve(context, tag))
            when {
                webView != null -> found(webView)
                SystemClock.uptimeMillis() >= until -> found(null)
                else -> handler.postDelayed(::look, EVERY_MS)
            }
        }
        look()
    }

    private fun resolve(
        context: ReactContext,
        tag: Int,
    ): View? =
        try {
            UIManagerHelper.getUIManagerForReactTag(context, tag)?.resolveView(tag)
        } catch (_: Throwable) {
            // Not made yet, or gone.
            null
        }

    /** The first WebView in [view] or under it, breadth first. */
    private fun webViewIn(view: View?): WebView? {
        val queue = ArrayDeque<View>()
        view?.let(queue::add)
        while (queue.isNotEmpty()) {
            val next = queue.removeFirst()
            if (next is WebView) return next
            if (next is ViewGroup) for (index in 0 until next.childCount) queue.add(next.getChildAt(index))
        }
        return null
    }

    /** The options of `recordOptions`, as webview.tsx writes them. Throws when they cannot be read. */
    fun options(json: String): WebViewOptions {
        val value = JSONObject(json)
        val origins = value.optJSONArray("allowedOrigins")
        val allowed = buildSet { if (origins != null) for (index in 0 until origins.length()) add(origins.getString(index)) }
        return WebViewOptions(allowedOrigins = allowed) {
            scriptUrl = value.optString("scriptUrl").ifEmpty { null }
            scriptIntegrity = value.optString("scriptIntegrity").ifEmpty { null }
            keepDataUrls = value.optBoolean("keepDataUrls", false)
        }
    }
}

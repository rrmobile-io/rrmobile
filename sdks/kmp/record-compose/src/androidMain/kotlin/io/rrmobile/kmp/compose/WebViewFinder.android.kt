package io.rrmobile.kmp.compose

import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.view.ViewParent
import android.view.ViewTreeObserver
import android.webkit.WebView
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.onGloballyPositioned
import androidx.compose.ui.layout.positionInWindow
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.unit.toSize
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.WebViewHandle
import io.rrmobile.kmp.WebViewOptions
import io.rrmobile.kmp.internal.Reports
import java.lang.ref.WeakReference
import java.util.WeakHashMap

@Composable
internal actual fun rememberWebViewFinder(): WebViewFinder? {
    val host = LocalView.current
    return remember(host) { AndroidWebViewFinder(host) }
}

/**
 * On Android the reader is the Android SDK's, so this module has no way into Compose's tree. It
 * finds the web view with what Android and Compose publish: Compose puts the view of an
 * `AndroidView` inside the view that hosts the composition, at the place the composable has, so
 * the first `WebView` under the host whose middle lies in the wrapper is the wrapper's
 * (feature spec 014, rule 58). While one screen opens over another, a web view of the screen that
 * leaves can lie there too. It is not taken: it has a wrapper of its own, or it was in its place
 * before this wrapper was here (rule 59).
 */
private class AndroidWebViewFinder(
    private val host: View,
) : WebViewFinder {
    /** Where the wrapper is in the window, in pixels, not cut by what is around it. */
    private var area: Rect? = null

    /**
     * The web views that were under the host when the wrapper came, by the view each was in, and
     * that no wrapper ever had. A web view of the wrapper's own is made later. One that Compose
     * or the app uses again was in a wrapper before, or is put in another view for this one.
     */
    private val before = WeakHashMap<WebView, WeakReference<ViewParent>>().also { note(host, it) }

    override fun modifier(changed: () -> Unit): Modifier =
        Modifier.onGloballyPositioned { coordinates ->
            area = if (coordinates.isAttached) Rect(coordinates.positionInWindow(), coordinates.size.toSize()) else null
            changed()
        }

    override fun onLayout(changed: () -> Unit): () -> Unit {
        // The host lays its views out when a library adds its web view, also after the wrapper's own layout.
        val listener = ViewTreeObserver.OnGlobalLayoutListener { changed() }
        val observer = host.viewTreeObserver
        if (observer.isAlive) observer.addOnGlobalLayoutListener(listener)
        return {
            val now = host.viewTreeObserver
            if (now.isAlive) now.removeOnGlobalLayoutListener(listener)
        }
    }

    private fun note(
        view: View,
        into: MutableMap<WebView, WeakReference<ViewParent>>,
    ) {
        if (view is WebView) {
            if (view !in wrapped) view.parent?.let { into[view] = WeakReference(it) }
        } else if (view is ViewGroup) {
            for (index in 0 until view.childCount) note(view.getChildAt(index) ?: continue, into)
        }
    }

    override fun find(
        current: Any?,
        taken: (Any) -> Boolean,
    ): Any? {
        // The one that was handed over stays the wrapper's for as long as the host shows it.
        if (current is WebView && current.isAttachedToWindow && isUnder(current)) return current
        val inside = area ?: return null
        return first(host, inside, IntArray(2), taken)
    }

    /** True for a web view that was where it is before this wrapper came, and that no wrapper had then. */
    private fun wasBefore(webView: WebView): Boolean = before[webView]?.get()?.let { it === webView.parent } == true

    private fun first(
        view: View,
        inside: Rect,
        place: IntArray,
        taken: (Any) -> Boolean,
    ): WebView? {
        if (view is WebView) {
            val shown = view.isAttachedToWindow && view.width > 0 && view.height > 0
            if (!shown || taken(view) || wasBefore(view)) return null
            view.getLocationInWindow(place)
            val x = place[0] + view.width / 2f
            val y = place[1] + view.height / 2f
            val holds = x >= inside.left - 1 && x <= inside.right + 1 && y >= inside.top - 1 && y <= inside.bottom + 1
            // A web view's own views are the system's: they are not searched.
            return view.takeIf { holds }
        }
        if (view is ViewGroup) {
            for (index in 0 until view.childCount) first(view.getChildAt(index), inside, place, taken)?.let { return it }
        }
        return null
    }

    private fun isUnder(view: View): Boolean {
        var current: Any? = view.parent
        while (current is View) {
            if (current === host) return true
            current = current.parent
        }
        return false
    }

    @OptIn(RRMobileInternalApi::class)
    override fun record(
        webView: Any,
        options: WebViewOptions,
    ): WebViewHandle {
        wrapped[webView as WebView] = true
        return RRMobile.recordWebView(webView, options)
    }

    @OptIn(RRMobileInternalApi::class)
    override fun report(error: Throwable) {
        // With no handler known, as for a recording the Android SDK started itself, the log says it.
        if (!Reports.report(error)) Log.w("rrmobile", error.message ?: error.toString())
    }

    private companion object {
        /** The web views a wrapper has or had. */
        val wrapped = WeakHashMap<WebView, Boolean>()
    }
}

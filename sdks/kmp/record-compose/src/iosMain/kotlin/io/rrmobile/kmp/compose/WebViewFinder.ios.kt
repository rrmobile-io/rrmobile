package io.rrmobile.kmp.compose

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.onGloballyPositioned
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.WebViewHandle
import io.rrmobile.kmp.WebViewOptions
import io.rrmobile.kmp.compose.internal.ComposeInternals
import io.rrmobile.kmp.compose.internal.nativeViewOf
import io.rrmobile.kmp.internal.IosAttach
import io.rrmobile.kmp.internal.IosSdk
import io.rrmobile.kmp.internal.Reports
import platform.UIKit.UIView
import platform.WebKit.WKWebView

@Composable
internal actual fun rememberWebViewFinder(): WebViewFinder? = remember { IosWebViewFinder() }

/**
 * On iOS the reader finds the native view of a `UIKitView` in Compose's own tree, and so does
 * the wrapper: the first `WKWebView` among the native views of the nodes inside it, a native
 * view itself or the first web view inside one (feature spec 014, rule 58).
 */
private class IosWebViewFinder : WebViewFinder {
    /** The wrapper's own node. */
    private var node: LayoutInfo? = null

    override fun modifier(changed: () -> Unit): Modifier =
        Modifier.onGloballyPositioned { coordinates ->
            node =
                try {
                    ComposeInternals.layoutInfo(coordinates)
                } catch (_: Throwable) {
                    null
                }
            changed()
        }

    // Compose tells nothing of a layout of its native views: the wrapper looks when it is laid out itself.
    override fun onLayout(changed: () -> Unit): () -> Unit = {}

    override fun find(
        current: Any?,
        taken: (Any) -> Boolean,
    ): Any? {
        val top = node?.takeIf { it.isAttached } ?: return null
        return first(top, 0)
    }

    private fun first(
        info: LayoutInfo,
        depth: Int,
    ): WKWebView? {
        if (depth > DEPTH) return null
        if (ComposeInternals.holdsNativeView(info)) {
            (nativeViewOf(info) as? UIView)?.let { webViewIn(it, 0) }?.let { return it }
        }
        for (child in ComposeInternals.children(info)) first(child, depth + 1)?.let { return it }
        return null
    }

    private fun webViewIn(
        view: UIView,
        depth: Int,
    ): WKWebView? {
        // A web view's own views are the system's: they are not searched.
        if (view is WKWebView) return view
        if (depth > DEPTH) return null
        for (sub in view.subviews) (sub as? UIView)?.let { webViewIn(it, depth + 1) }?.let { return it }
        return null
    }

    override fun record(
        webView: Any,
        options: WebViewOptions,
    ): WebViewHandle = RRMobile.recordWebView(webView as WKWebView, options)

    override fun report(error: Throwable) {
        val attached = IosAttach.attachment.value
        val told = attached != null && Reports.tell(attached.own?.errorHandler ?: attached.functions.errorHandler, error)
        // With no handler known, as for a recording Swift started with no attach, the log says it.
        if (!told) IosSdk.log("rrmobile: ${error.message ?: error.toString()}")
    }

    private companion object {
        const val DEPTH = 200
    }
}

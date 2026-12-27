@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal

import android.os.SystemClock
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import io.rrmobile.android.WebViewHandle
import io.rrmobile.android.WebViewOptions
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.GuestNativeView
import io.rrmobile.android.guest.RRMobileGuestApi
import io.rrmobile.android.internal.web.WebViewRegistry
import java.lang.ref.WeakReference
import java.util.WeakHashMap

/** The web views inside what guests show (feature spec 012, rules 42, 43, 52 and 53). Main thread only. */
internal object GuestWebs {
    private const val WEB_WAIT_MS = 2_000L

    /** The wireframe of the guest's that stands for a recorded web view. */
    private val webIds = WeakHashMap<WebView, Long>()

    /** A web view inside what a guest shows, whose pages are recorded (rule 42). */
    class Web(
        val native: GuestNativeView,
        val since: Long,
    ) {
        var view: WeakReference<WebView>? = null
        var handle: WebViewHandle? = null
        var reported = false
    }

    /**
     * A web view the guest had recorded before it named it (rule 52), or one it named before and
     * does not name now (rule 43): no wireframe of the guest's stands for it.
     */
    class Prepared(
        val options: WebViewOptions,
        val handle: WebViewHandle,
    ) {
        /** When a reading first saw it unnamed while the guest's subtree was here, or 0. */
        var since = 0L
    }

    fun prepareWebView(
        guest: Guest,
        view: View,
        options: WebViewOptions,
    ): Boolean {
        val web = (if (guest.left) null else firstWebView(view)) ?: return false
        // Named already, or prepared with the same options: its pages are recorded.
        val known = webIds.containsKey(web) || guest.prepared[web]?.let { same(it.options, options) } == true
        if (!known) guest.prepared[web] = Prepared(options, WebViewRegistry.record(web, options))
        return true
    }

    fun forgetWebView(
        guest: Guest,
        view: View,
    ) {
        val web = firstWebView(view) ?: return
        guest.prepared
            .remove(web)
            ?.handle
            ?.stop()
    }

    /**
     * True for a web view a guest prepared and has not named: what its page sends waits, since
     * the wireframe it belongs to is not known (rule 53).
     */
    fun holds(view: WebView): Boolean = Guests.any { it.prepared.containsKey(view) }

    /** The ID a web view's page events carry, when the web view is inside what a guest shows (rule 42). */
    fun webId(view: WebView): Long? = if (webIds.isEmpty()) null else webIds[view]

    /** The guest named [views] as the native views it shows. */
    fun named(
        guest: Guest,
        views: List<GuestNativeView>,
    ) {
        val named = HashMap<Long, GuestNativeView>()
        for (view in views) {
            if (view.web != null) {
                named[view.id] = view
            } else if (guest.prepared.isNotEmpty()) {
                // The marker around it is gone: a web view like any other (rule 44).
                forgetWebView(guest, view.view)
            }
        }
        val entries = guest.webs.entries.iterator()
        while (entries.hasNext()) {
            val (id, web) = entries.next()
            val now = named[id]
            if (now != null && now.view === web.native.view && same(now.web, web.native.web)) continue
            entries.remove()
            // Named with other options, or with no marker around it any more: this recording of its pages is over.
            val again = views.firstOrNull { it.view === web.native.view }
            if (again != null && !same(again.web, web.native.web)) drop(web) else putAside(guest, web)
        }
        val now = SystemClock.uptimeMillis()
        for ((id, view) in named) if (id !in guest.webs) guest.webs[id] = Web(view, now).also { find(guest, it) }
    }

    fun leave(guest: Guest) {
        for (web in guest.webs.values) drop(web)
        guest.webs.clear()
        for (prepared in guest.prepared.values) prepared.handle.stop()
        guest.prepared.clear()
    }

    /**
     * In each reading that finds the guest's view. Starts recording the pages of the web views it
     * could not find before, and says which of them a block hides: [hidden] is true while the
     * guest's own view is hidden.
     */
    fun readWebs(
        guest: Guest,
        hidden: Boolean,
        found: MutableMap<WebView, Boolean>,
    ) {
        if (guest.webs.isEmpty() && guest.prepared.isEmpty()) return
        val now = SystemClock.uptimeMillis()
        for ((view, prepared) in guest.prepared) {
            // A prepared web view the guest does not name within two seconds of its subtree is one
            // it does not record, such as one inside a block marker: its pages are not recorded.
            if (hidden) {
                found[view] = true
            } else if (!guest.hasTree) {
                prepared.since = 0L
            } else {
                if (prepared.since == 0L) prepared.since = now
                if (now - prepared.since >= WEB_WAIT_MS) found[view] = true
            }
        }
        for (web in guest.webs.values) {
            if (web.handle == null) find(guest, web)
            val view = web.view?.get()
            if (view != null) {
                found[view] = hidden
            } else if (!web.reported && now - web.since >= WEB_WAIT_MS) {
                web.reported = true
                Guests.recorder
                    ?.reportError(
                        IllegalStateException("RRWebView: no web view was found inside the native view, so its pages are not recorded"),
                    )
            }
        }
    }

    /** The first web view inside the native view, and the recording of its pages. */
    private fun find(
        guest: Guest,
        web: Web,
    ) {
        val options = web.native.web ?: return
        val view = firstWebView(web.native.view) ?: return
        web.view = WeakReference(view)
        webIds[view] = web.native.id
        // One the guest prepared with the same options is recorded already, and stays so (rule 52).
        val prepared = guest.prepared.remove(view)
        if (prepared != null && same(prepared.options, options)) {
            web.handle = prepared.handle
            WebViewRegistry.resume(view)
        } else {
            web.handle = WebViewRegistry.record(view, options)
        }
    }

    /**
     * The guest no longer names [web], as when another page covers it. Its page is paused and not
     * let go: a page that is loaded could not be recorded again until it loads anew (rule 43).
     */
    private fun putAside(
        guest: Guest,
        web: Web,
    ) {
        val view = web.view?.get()
        val handle = web.handle
        val options = web.native.web
        if (view == null || handle == null || options == null) return drop(web)
        // The page's last event still carries the guest's ID.
        WebViewRegistry.pause(view)
        webIds.remove(view)
        guest.prepared[view] = Prepared(options, handle)
    }

    /** Stops recording the pages of [web]. The page's last event still carries the guest's ID. */
    private fun drop(web: Web) {
        web.handle?.stop()
        web.view?.get()?.let { webIds.remove(it) }
    }
}

private fun firstWebView(view: View): WebView? =
    when (view) {
        is WebView -> view
        is ViewGroup -> (0 until view.childCount).firstNotNullOfOrNull { index -> view.getChildAt(index)?.let(::firstWebView) }
        else -> null
    }

private fun same(
    one: WebViewOptions?,
    other: WebViewOptions?,
): Boolean =
    one === other ||
        (
            one != null && other != null && one.allowedOrigins == other.allowedOrigins &&
                one.scriptUrl == other.scriptUrl && one.scriptIntegrity == other.scriptIntegrity &&
                one.keepDataUrls == other.keepDataUrls
        )

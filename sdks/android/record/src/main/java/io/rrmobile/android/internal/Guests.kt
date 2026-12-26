@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android.internal

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.util.Log
import android.view.View
import android.view.ViewGroup
import android.webkit.WebView
import io.rrmobile.android.WebViewHandle
import io.rrmobile.android.WebViewOptions
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.GuestListener
import io.rrmobile.android.guest.GuestNativeView
import io.rrmobile.android.guest.RRMobileGuestApi
import io.rrmobile.android.internal.recorder.Recorder
import io.rrmobile.android.internal.web.WebViewRegistry
import java.lang.ref.WeakReference
import java.util.WeakHashMap

/**
 * The guests that joined (feature spec 012, rule 4), and the recording they are in. A guest
 * outlives a recording: it is in each one that starts while it is here.
 */
internal object Guests {
    /** What the code that starts a recording for a guest says about it. */
    class Description(
        val platform: String,
        val appVersion: String?,
        val appBuild: String?,
    )

    private const val ID_RANGE = 1_000_000_000L
    private const val WAIT_MS = 300L
    private const val NO_GUEST_MS = 5_000L
    private const val WEB_WAIT_MS = 2_000L
    private const val FLUTTER_VIEW = "io.flutter.embedding.android.FlutterView"

    private val main = Handler(Looper.getMainLooper())

    /** Main thread only. */
    private val joined = ArrayList<Guest>()
    private var count = 0
    private var warned = false
    private var noGuestSince = 0L
    private var warnedHidden = false
    private val flutter = HashMap<Class<*>, Boolean>()

    @Volatile
    var recorder: Recorder? = null
        private set

    /** For the next recording, when a guest's code starts it. Main thread. */
    var next: Description? = null

    fun join(listener: GuestListener): Guest {
        count++
        val guest = Guest(count * ID_RANGE, listener)
        joined.add(guest)
        noGuestSince = 0L
        return guest
    }

    fun leave(guest: Guest) {
        if (guest.left) return
        guest.left = true
        guest.view = null
        guest.natives = emptyList()
        for (web in guest.webs.values) drop(web)
        guest.webs.clear()
        for (prepared in guest.prepared.values) prepared.handle.stop()
        guest.prepared.clear()
        joined.remove(guest)
        recorder?.guestLeft(guest)
    }

    fun setView(
        guest: Guest,
        view: View?,
    ) {
        if (guest.left || guest.view === view) return
        guest.view = view
        recorder?.guestsChanged()
    }

    fun options(): Map<String, Any?>? = recorder?.guests?.options()

    /**
     * Main thread. True for a window that holds a native view of a guest's and is not the window
     * of the guest's own view: Flutter draws some native views in a window of their own, which is
     * not on the screen (feature spec 012, rule 36).
     */
    fun holdsNative(window: View): Boolean {
        for (guest in joined) {
            if (guest.natives.isEmpty() || guest.view?.rootView === window) continue
            for (native in guest.natives) if (native.view.rootView === window) return true
        }
        return false
    }

    /** A web view inside what a guest shows, whose pages are recorded (feature spec 012, rule 42). */
    class Web(
        val native: GuestNativeView,
        val since: Long,
    ) {
        var view: WeakReference<WebView>? = null
        var handle: WebViewHandle? = null
        var reported = false
    }

    /**
     * A web view the guest had recorded before it named it (feature spec 012, rule 52): no
     * wireframe of the guest's stands for it yet.
     */
    class Prepared(
        val options: WebViewOptions,
        val handle: WebViewHandle,
    ) {
        /** When a reading first saw it unnamed while the guest's subtree was here, or 0. */
        var since = 0L
    }

    /** Main thread. */
    fun prepareWebView(
        guest: Guest,
        view: View,
        options: WebViewOptions,
    ): Boolean {
        if (guest.left) return false
        val web = firstWebView(view) ?: return false
        // Named already: its pages are recorded.
        if (webIds.containsKey(web)) return true
        if (guest.prepared[web]?.let { same(it.options, options) } == true) return true
        guest.prepared[web] = Prepared(options, WebViewRegistry.record(web, options))
        return true
    }

    /** Main thread. */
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
     * Main thread. True for a web view a guest prepared and has not named: what its page sends
     * waits, since the wireframe it belongs to is not known (rule 53).
     */
    fun holds(view: WebView): Boolean {
        for (guest in joined) if (guest.prepared.containsKey(view)) return true
        return false
    }

    /** The wireframe of the guest's that stands for a recorded web view. Main thread. */
    private val webIds = WeakHashMap<WebView, Long>()

    /** Main thread. The ID a web view's page events carry, when the web view is inside what a guest shows (rule 42). */
    fun webId(view: WebView): Long? = if (webIds.isEmpty()) null else webIds[view]

    /** Main thread. */
    fun setNativeViews(
        guest: Guest,
        views: List<GuestNativeView>,
    ) {
        if (guest.left) return
        guest.natives = views.toList()
        // The pages of a web view that is no longer named, or named with other options, are no longer recorded (rule 43).
        val named = HashMap<Long, GuestNativeView>()
        for (view in views) if (view.web != null) named[view.id] = view
        val entries = guest.webs.entries.iterator()
        while (entries.hasNext()) {
            val (id, web) = entries.next()
            val now = named[id]
            if (now == null || now.view !== web.native.view || !same(now.web, web.native.web)) {
                drop(web)
                entries.remove()
            }
        }
        val now = SystemClock.uptimeMillis()
        for ((id, view) in named) if (id !in guest.webs) guest.webs[id] = Web(view, now).also { find(guest, it) }
        recorder?.guestsChanged()
    }

    /**
     * Main thread, in each reading that finds the guest's view. Starts recording the pages of the
     * web views it could not find before, and says which of them a block hides: [hidden] is true
     * while the guest's own view is hidden.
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
                recorder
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
        web.handle = if (prepared != null && same(prepared.options, options)) prepared.handle else WebViewRegistry.record(view, options)
    }

    /** Stops recording the pages of [web]. The page's last event still carries the guest's ID. */
    private fun drop(web: Web) {
        web.handle?.stop()
        web.view?.get()?.let { webIds.remove(it) }
    }

    private fun firstWebView(view: View): WebView? {
        if (view is WebView) return view
        if (view is ViewGroup) {
            for (index in 0 until view.childCount) firstWebView(view.getChildAt(index) ?: continue)?.let { return it }
        }
        return null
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

    /** The guest that [view] shows. Main thread. */
    fun of(view: View): Guest? {
        if (joined.isEmpty()) return null
        for (guest in joined) if (guest.view === view) return guest
        return null
    }

    /**
     * True for a view that shows Flutter. One with no guest is a placeholder (rule 10): nothing
     * inside it says what Flutter drew.
     */
    fun isFlutter(view: View): Boolean =
        flutter.getOrPut(view.javaClass) {
            var current: Class<*>? = view.javaClass
            var found = false
            while (current != null && current != View::class.java) {
                if (current.name == FLUTTER_VIEW) {
                    found = true
                    break
                }
                current = current.superclass
            }
            found
        }

    /**
     * One warning, when a Flutter view has been recorded with no guest for five seconds
     * (rule 10). A recording that native code starts sees the view before Dart has attached.
     */
    fun warnNoGuest() {
        if (warned) return
        val now = SystemClock.uptimeMillis()
        if (noGuestSince == 0L) noGuestSince = now
        if (now - noGuestSince < NO_GUEST_MS) return
        warned = true
        Log.w("rrmobile", "A Flutter view is recorded as a placeholder: call RRMobile.attach() in Dart to record what it shows.")
    }

    /** One warning, the first time a guest's view is hidden by a mask or an ignore of this SDK's. */
    fun warnHidden() {
        if (warnedHidden) return
        warnedHidden = true
        Log
            .w(
                "rrmobile",
                "A Flutter view under a mask or an ignore marker of the Android SDK is recorded as a placeholder: put the markers in Dart.",
            )
    }

    /**
     * True while the host waits for a guest that is on the screen and has handed over no subtree
     * yet in this recording: for at most 300 ms for each guest, from the first time it is asked
     * (feature spec 012, rule 18). Main thread.
     */
    fun waiting(now: Long): Boolean {
        var waiting = false
        for (guest in joined) {
            val view = guest.view ?: continue
            if (guest.hasTree || !view.isAttachedToWindow || !view.isShown) continue
            if (guest.waitSince == 0L) guest.waitSince = now
            if (now - guest.waitSince < WAIT_MS) waiting = true
        }
        return waiting
    }

    /** Main thread. */
    fun recordingStarted(started: Recorder) {
        recorder = started
        val options = started.guests.options()
        for (guest in joined.toList()) {
            guest.hasTree = false
            guest.waitSince = 0L
            tell(guest, options)
        }
    }

    /** Any thread. */
    fun recordingStopped(stopped: Recorder) {
        if (recorder !== stopped) return
        recorder = null
        val told =
            Runnable {
                if (recorder != null) return@Runnable
                for (guest in joined.toList()) {
                    guest.hasTree = false
                    guest.waitSince = 0L
                    tell(guest, null)
                }
            }
        if (Looper.myLooper() == Looper.getMainLooper()) told.run() else main.post(told)
    }

    /** Any thread. */
    fun wantTree(guest: Guest) {
        try {
            guest.listener.onTreeWanted()
        } catch (_: Throwable) {
            // A guest's own failure is not the recording's.
        }
    }

    private fun tell(
        guest: Guest,
        options: Map<String, Any?>?,
    ) {
        try {
            guest.listener.onRecording(options)
        } catch (_: Throwable) {
        }
    }
}

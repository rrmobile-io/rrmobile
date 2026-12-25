package io.rrmobile.android.internal

import android.os.Handler
import android.os.Looper
import android.webkit.WebView
import androidx.webkit.JavaScriptReplyProxy
import androidx.webkit.ScriptHandler
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import io.rrmobile.android.WebViewHandle
import io.rrmobile.android.WebViewOptions
import java.lang.ref.WeakReference
import java.util.WeakHashMap

/**
 * The web views passed to `recordWebView`, and the bridge to the pages they show (feature 004,
 * specs/platforms/android.md#web-views). Everything here runs on the main thread.
 *
 * The page's script says hello when its document starts. The registry answers the top frame with
 * the options when a recording is active, and a frame of another listed origin once the top
 * frame's page sends events. The top frame's events go to the active recording, which emits them
 * as web page events carrying the id of the web view's `web` wireframe.
 *
 * A web view inside a blocked view is not recorded. Whether it is, is known only once the UI has
 * been read, so the events of a web view that no reading has looked at yet are held until the
 * next reading.
 */
internal object WebViewRegistry {
    private const val EVENT_PREFIX = """{"t":"event","e":"""
    private const val MAX_HELD = 2_000
    private const val MAX_PENDING_ERRORS = 20

    private val main = Handler(Looper.getMainLooper())
    private val entries = WeakHashMap<WebView, Entry>()
    private var recorder: Recorder? = null

    /** Errors from a time when no recording was active. The next recording reports them. */
    private val pendingErrors = ArrayList<Throwable>()

    private class Entry(
        val origins: WebOrigins,
    ) {
        var script: ScriptHandler? = null

        /** The top frame of the page the web view shows, once its script said hello. */
        var top: JavaScriptReplyProxy? = null

        /**
         * The web view's URL when the top frame last said hello. Only a page of a listed origin
         * says hello, so this URL counts as listed until it changes: a page loaded from a string
         * with a listed base URL has the URL `about:blank` (specs/platforms/android.md#web-views, rule 6).
         */
        var helloUrl: String? = null

        /** The top frame's page has sent events since its script said hello, during this recording. */
        var started = false

        /** Frames of other listed origins in the page: started ones, and ones that wait for the top frame. */
        val frames = ArrayList<JavaScriptReplyProxy>()
        val waiting = ArrayList<JavaScriptReplyProxy>()

        /** Events of the page are in the recording, and no `left` has followed them. */
        var shown = false

        /** Whether the web view is in a blocked view; null until a reading looks during this recording. */
        var blocked: Boolean? = null

        /** Messages that wait for a reading to say whether the web view is blocked. Null stands for `left`. */
        val held = ArrayList<String?>()

        /** Errors the page reported during this recording, so a page that reloads does not report the same one again. */
        val reported = HashSet<String>()

        fun reset() {
            started = false
            shown = false
            blocked = null
            held.clear()
            reported.clear()
        }
    }

    private val listener =
        WebViewCompat.WebMessageListener { view, message, _, isMainFrame, replyProxy ->
            // The script sends text only. Anything else did not come from it.
            val data =
                try {
                    message.data
                } catch (_: Throwable) {
                    null
                } ?: return@WebMessageListener
            onMain {
                val entry = entries[view] ?: return@onMain
                try {
                    receive(view, entry, data, isMainFrame, replyProxy)
                } catch (error: Throwable) {
                    report(error)
                }
            }
        }

    fun record(
        webView: WebView,
        options: WebViewOptions,
    ): WebViewHandle {
        if (Looper.myLooper() != Looper.getMainLooper()) {
            report(IllegalStateException("RRMobile.recordWebView must be called on the main thread"))
            return WebViewHandle {}
        }
        // A second call for the same web view replaces the first.
        entries[webView]?.let { stop(webView, it) }

        val origins =
            WebOrigins.parse(options.allowedOrigins).getOrElse {
                report(it)
                return WebViewHandle {}
            }
        if ((options.scriptUrl == null) != (options.scriptIntegrity == null)) {
            report(IllegalArgumentException("scriptUrl and scriptIntegrity must be set together"))
            return WebViewHandle {}
        }
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT) ||
            !WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)
        ) {
            report(
                UnsupportedOperationException(
                    "This WebView cannot run a script at the start of a page or receive its messages, so its pages are not recorded",
                ),
            )
            return WebViewHandle {}
        }
        val entry = Entry(origins)
        val script =
            WebPageScript.source(
                options.scriptUrl ?: WebViewOptions.DEFAULT_SCRIPT_URL,
                options.scriptIntegrity ?: WebViewOptions.DEFAULT_SCRIPT_INTEGRITY,
                options.keepDataUrls,
            )
        try {
            WebViewCompat.addWebMessageListener(webView, WebPageScript.BRIDGE, options.allowedOrigins, listener)
            entry.script = WebViewCompat.addDocumentStartJavaScript(webView, script, options.allowedOrigins)
        } catch (error: Throwable) {
            try {
                WebViewCompat.removeWebMessageListener(webView, WebPageScript.BRIDGE)
            } catch (_: Throwable) {
            }
            report(error)
            return WebViewHandle {}
        }
        entries[webView] = entry
        val ref = WeakReference(webView)
        return WebViewHandle {
            onMain {
                val view = ref.get() ?: return@onMain
                if (entries[view] === entry) stop(view, entry)
            }
        }
    }

    /** Stops recording the pages of [webView], if they are recorded. */
    fun stop(webView: WebView) {
        onMain { entries[webView]?.let { stop(webView, it) } }
    }

    /** Whether the pages of [webView] are recorded: it is a `web` wireframe. */
    fun isRecorded(webView: WebView): Boolean = entries.containsKey(webView)

    fun isRecordingAny(): Boolean = entries.isNotEmpty()

    /** Main thread, right after [recorder] started. */
    fun recordingStarted(recorder: Recorder) {
        this.recorder = recorder
        for (error in pendingErrors) recorder.reportError(error)
        pendingErrors.clear()
        for (entry in entries.values) {
            entry.reset()
            entry.top?.let { send(it, recorder.pageStart) }
        }
    }

    /** Any thread, after [recorder] stopped. */
    fun recordingStopped(recorder: Recorder) {
        onMain {
            if (this.recorder !== recorder) return@onMain
            this.recorder = null
            for (entry in entries.values) {
                entry.top?.let { send(it, WebPageOptions.STOP) }
                for (frame in entry.frames) send(frame, WebPageOptions.STOP)
                entry.waiting.addAll(entry.frames)
                entry.frames.clear()
                entry.reset()
            }
        }
    }

    /**
     * Main thread, at the end of each reading of [recorder]. [found] holds the recorded web views
     * the reading found, and whether each is blocked. A web view the reading did not find keeps
     * what an earlier reading said, or is not blocked when none has.
     */
    fun afterRead(
        recorder: Recorder,
        found: Map<WebView, Boolean>,
    ) {
        if (this.recorder !== recorder) return
        for ((view, entry) in entries.entries.toList()) {
            // A guest has not said yet which wireframe the web view is (feature spec 012, rule 53).
            if (view !in found && entry.blocked == null && Guests.holds(view)) continue
            val blocked = found[view] ?: entry.blocked ?: false
            if (blocked && entry.blocked != true && entry.shown) {
                recorder.webLeft(view)
                entry.shown = false
            }
            entry.blocked = blocked
            if (entry.held.isNotEmpty()) {
                if (!blocked) {
                    for (message in entry.held) {
                        if (message == null) left(recorder, view, entry) else event(recorder, view, entry, message)
                    }
                }
                entry.held.clear()
            }
            // The web view went to a page whose origin is not listed, or it was destroyed.
            if (entry.shown && !listed(view, entry)) left(recorder, view, entry)
        }
    }

    private fun receive(
        view: WebView,
        entry: Entry,
        data: String,
        isMainFrame: Boolean,
        proxy: JavaScriptReplyProxy,
    ) {
        if (data.startsWith(EVENT_PREFIX)) {
            // The bridge takes events only from the top frame (specs/platforms/android.md#web-views, rule 5).
            if (isMainFrame) pageEvent(view, entry, data)
            return
        }
        val message = Json.read(data) as? Map<*, *> ?: return
        when (message["t"]) {
            // A frame with a page of another origin around it is not recorded (feature spec 004, rule 4).
            "hello" -> {
                if (isMainFrame) {
                    hello(view, entry, proxy)
                } else if (entry.origins.matchesAll(message["a"])) {
                    frame(entry, proxy)
                }
            }

            "error" -> {
                val text = message["m"] as? String ?: "A recorded page reported an error"
                if (entry.reported.add(text)) report(IllegalStateException(text))
                if (isMainFrame && message["left"] == true) pageLeft(view, entry)
            }
        }
    }

    /** A new document in the top frame. Frames of the page before it are gone. */
    private fun hello(
        view: WebView,
        entry: Entry,
        proxy: JavaScriptReplyProxy,
    ) {
        entry.top = proxy
        entry.helloUrl = urlOf(view)
        entry.started = false
        entry.frames.clear()
        entry.waiting.clear()
        recorder?.let { send(proxy, it.pageStart) }
    }

    /** A frame of another listed origin. It is recorded only while the top frame's page is. */
    private fun frame(
        entry: Entry,
        proxy: JavaScriptReplyProxy,
    ) {
        val recorder = recorder
        if (recorder != null && entry.started) {
            entry.frames.add(proxy)
            send(proxy, recorder.pageStart)
        } else {
            entry.waiting.add(proxy)
        }
    }

    private fun pageEvent(
        view: WebView,
        entry: Entry,
        data: String,
    ) {
        val recorder = recorder ?: return
        if (!entry.started) {
            entry.started = true
            for (frame in entry.waiting) send(frame, recorder.pageStart)
            entry.frames.addAll(entry.waiting)
            entry.waiting.clear()
        }
        when (entry.blocked) {
            null -> {
                if (entry.held.size < MAX_HELD) entry.held.add(data)
            }

            true -> {}

            false -> {
                event(recorder, view, entry, data)
            }
        }
    }

    /** The top frame's page stopped being recorded: its script failed. */
    private fun pageLeft(
        view: WebView,
        entry: Entry,
    ) {
        val recorder = recorder ?: return
        when (entry.blocked) {
            null -> {
                entry.held.add(null)
            }

            true -> {}

            false -> {
                // Also when nothing of the page was shown: the script in it could not load or start.
                entry.shown = true
                left(recorder, view, entry)
            }
        }
    }

    private fun event(
        recorder: Recorder,
        view: WebView,
        entry: Entry,
        data: String,
    ) {
        recorder.webEvent(view, data)
        entry.shown = true
    }

    private fun left(
        recorder: Recorder,
        view: WebView,
        entry: Entry,
    ) {
        if (!entry.shown) return
        recorder.webLeft(view)
        entry.shown = false
    }

    private fun stop(
        view: WebView,
        entry: Entry,
    ) {
        entries.remove(view)
        try {
            entry.script?.remove()
        } catch (_: Throwable) {
        }
        try {
            WebViewCompat.removeWebMessageListener(view, WebPageScript.BRIDGE)
        } catch (_: Throwable) {
            // A destroyed web view.
        }
        entry.top?.let { send(it, WebPageOptions.STOP) }
        for (frame in entry.frames) send(frame, WebPageOptions.STOP)
        val recorder = recorder
        if (recorder != null && entry.blocked != true) left(recorder, view, entry)
    }

    /** Whether the web view shows a page of a listed origin, or the page that last said hello. */
    private fun listed(
        view: WebView,
        entry: Entry,
    ): Boolean {
        val url = urlOf(view)
        return entry.origins.matches(url) || (url != null && url == entry.helloUrl)
    }

    private fun urlOf(view: WebView): String? =
        try {
            view.url
        } catch (_: Throwable) {
            null
        }

    private fun send(
        proxy: JavaScriptReplyProxy,
        message: String,
    ) {
        try {
            proxy.postMessage(message)
        } catch (_: Throwable) {
            // A frame that is gone.
        }
    }

    private fun report(error: Throwable) {
        onMain {
            val recorder = recorder
            if (recorder != null) {
                recorder.reportError(error)
            } else if (pendingErrors.size < MAX_PENDING_ERRORS) {
                pendingErrors.add(error)
            }
        }
    }

    private inline fun onMain(crossinline block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) block() else main.post { block() }
    }
}

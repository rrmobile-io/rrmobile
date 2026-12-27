package io.rrmobile.android.internal.recorder

import android.webkit.WebView
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.internal.GuestWebs
import io.rrmobile.android.internal.IdRegistry
import io.rrmobile.android.internal.events.Pipeline
import io.rrmobile.android.internal.web.WebPageOptions
import io.rrmobile.android.internal.web.WebPages

/** Records what the pages of recorded web views send (feature 004). */
internal class WebEvents(
    private val options: RecordOptions,
    private val ids: IdRegistry,
    private val queue: EventQueue,
    private val pipeline: Pipeline,
) {
    private val webPages = WebPages(options.transformImageUrlFn, queue::report)

    /** The message that starts rrweb in a recorded page, with this recording's options (feature 004). Main thread. */
    val pageStart: String by lazy(LazyThreadSafetyMode.NONE) { WebPageOptions.start(options) }

    /** Main thread. An event of the page in [webView], as the message the page sent (feature 004). */
    fun event(
        webView: WebView,
        message: String,
    ) {
        val id = webId(webView)
        queue.enqueue { timestamp -> webPages.event(id, message)?.let { web(it, timestamp) } }
    }

    /** Main thread. The page in [webView] is no longer recorded. */
    fun left(webView: WebView) {
        val id = webId(webView)
        queue.enqueue { timestamp -> web(webPages.left(id), timestamp) }
    }

    /** The wireframe a web view's page events belong to: the guest's, for a web view inside what a guest shows (feature spec 012, rule 42). */
    private fun webId(webView: WebView): Number = GuestWebs.webId(webView) ?: ids.of(webView)

    /** A web page event: a plugin event, which does not count towards a checkout (specs/format/events.md#web-pages). */
    private fun web(
        payload: Map<String, Any?>,
        timestamp: Long,
    ) {
        pipeline.extra(Pipeline.EVENT_PLUGIN, linkedMapOf("plugin" to WEB_PLUGIN, "payload" to payload), timestamp)
    }

    private companion object {
        const val WEB_PLUGIN = "rrmobile/web@1"
    }
}

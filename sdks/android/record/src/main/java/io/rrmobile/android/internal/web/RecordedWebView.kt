package io.rrmobile.android.internal.web

import androidx.webkit.JavaScriptReplyProxy
import androidx.webkit.ScriptHandler

/** One web view passed to `recordWebView`, and what is known of the page it shows. Main thread only. */
internal class RecordedWebView(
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

    /** The guest that shows the web view does not show it now (feature spec 012, rule 43): its page is not recorded. */
    var paused = false

    val errors = PageErrors()

    fun reset() {
        started = false
        shown = false
        blocked = null
        held.clear()
        errors.clear()
    }
}

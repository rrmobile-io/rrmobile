package io.rrmobile.android.guest

import android.view.View
import io.rrmobile.android.WebViewOptions
import io.rrmobile.android.internal.GuestSensitiveMark
import io.rrmobile.android.internal.GuestWebs
import io.rrmobile.android.internal.Guests

/**
 * Marks the entry for a guest recorder (feature spec 012, rule 3). It is for rrmobile's own
 * Flutter packages, not part of the SDK's API, and changes without notice.
 */
@RequiresOptIn(level = RequiresOptIn.Level.ERROR, message = "The entry for a guest recorder is not part of the rrmobile API.")
@Retention(AnnotationRetention.BINARY)
@Target(AnnotationTarget.CLASS, AnnotationTarget.FUNCTION, AnnotationTarget.PROPERTY)
public annotation class RRMobileGuestApi

/** What the host tells a guest. */
@RRMobileGuestApi
public interface GuestListener {
    /**
     * Main thread. A recording started: [options] holds its options that are data (rule 30).
     * Null when the recording stopped. A guest hands over its whole subtree after each start.
     */
    public fun onRecording(options: Map<String, Any?>?)

    /** Any thread. The host's copy of the guest's subtree is of no use: hand over the whole subtree again. */
    public fun onTreeWanted()
}

/**
 * A toolkit that draws its own screens inside a native view and reads them itself, such as
 * Flutter. The native recorder is its host: it owns the recording and makes every event
 * (feature spec 012, rule 2). The guest hands over what its view shows, already masked.
 */
@RRMobileGuestApi
public class Guest internal constructor(
    /** Added to every wireframe ID the guest makes, so its IDs never meet the host's (rule 21). */
    public val idBase: Long,
    internal val listener: GuestListener,
) {
    /** The native view that shows the guest. Written on the main thread. */
    @Volatile
    internal var view: View? = null

    /** True once the guest handed over a subtree in the active recording. */
    @Volatile
    internal var hasTree = false

    /** When the host began to wait for that subtree, or 0. Main thread. */
    internal var waitSince = 0L

    /** Where [view] starts in the root wireframe, in points, at the host's last reading. */
    @Volatile
    internal var originX = 0f

    @Volatile
    internal var originY = 0f

    @Volatile
    internal var left = false

    /** What [setSensitiveContent] said last. */
    @Volatile
    internal var sensitiveContent = false

    /** Whether a mark on [view] as sensitive is the toolkit's own. Main thread. */
    internal val sensitiveMark = GuestSensitiveMark()

    /** The native views inside what the guest shows, as the guest last named them. Main thread. */
    internal var natives: List<GuestNativeView> = emptyList()

    /** The web views among [natives] whose pages are recorded, by the ID of their wireframe. Main thread. */
    internal val webs = HashMap<Long, GuestWebs.Web>()

    /** The web views the guest prepared and has not named among [natives] yet, or no longer names. Main thread. */
    internal val prepared = java.util.WeakHashMap<android.webkit.WebView, GuestWebs.Prepared>()

    /** The options that are data of the active recording, or null when none is active. Main thread. */
    public val recording: Map<String, Any?>? get() = Guests.options()

    /** Main thread. The native view that shows the guest, or null while it has none. */
    public fun setView(view: View?): Unit = Guests.setView(this, view)

    /**
     * Any thread. The guest's whole subtree: [node] is a `view` wireframe with everything inside
     * it, in the shape of specs/format/wireframes.md, placed at 0, 0 of the guest's view. Null
     * when the guest shows nothing. [toolkit] is the guest's part of the meta event's `toolkit`.
     */
    public fun tree(
        node: Map<String, Any?>?,
        toolkit: String,
    ) {
        if (left) return
        hasTree = true
        Guests.recorder?.guests?.tree(this, node, toolkit)
    }

    /**
     * Any thread. The `data` of one incremental event about the guest's subtree, as
     * specs/format/events.md defines it: a UI change, a scroll, an input, a touch interaction or
     * a touch move. The places of touches are measured in the guest's view.
     */
    public fun change(data: Map<String, Any?>) {
        if (left) return
        Guests.recorder?.guests?.change(this, data)
    }

    /**
     * Main thread. The native views inside what the guest shows, all of them: the list replaces
     * the one before. The host reads each by its own rules and puts what it finds inside the
     * guest's wireframe with [GuestNativeView.id] (rule 33).
     */
    public fun setNativeViews(views: List<GuestNativeView>): Unit = Guests.setNativeViews(this, views)

    /**
     * Main thread. Has the pages of the first web view inside [view] recorded from now on, with or
     * without a recording, before the guest names the view in [setNativeViews]: a page that
     * starts to load after this call is recorded from its start (rule 52). Its events wait for
     * the guest to name the view. False when [view] holds no web view yet.
     */
    public fun prepareWebView(
        view: View,
        options: WebViewOptions,
    ): Boolean = GuestWebs.prepareWebView(this, view, options)

    /** Main thread. The guest no longer shows the web view inside [view], which it prepared and has not named. */
    public fun forgetWebView(view: View): Unit = GuestWebs.forgetWebView(this, view)

    /**
     * Any thread. True while what the guest shows holds content for which its toolkit marks the
     * whole of the guest's view as sensitive (`View.setContentSensitivity`), as Flutter does for
     * its `SensitiveContent` widget. The guest masks that content itself, so the mark does not
     * hide the rest of what it shows (rule 55). A mark the app put on the view before still does.
     */
    public fun setSensitiveContent(shown: Boolean) {
        sensitiveContent = shown
    }

    /** Any thread. What a record plugin that runs in the guest observed (rule 26). */
    public fun plugin(
        name: String,
        payload: Any?,
    ) {
        if (left) return
        Guests.recorder?.guests?.plugin(name, payload)
    }

    /** Main thread. The guest leaves: its view is a placeholder from the next reading on (rule 10). */
    public fun leave(): Unit = Guests.leave(this)
}

/**
 * A native view inside what a guest shows (feature spec 012, rules 31 to 44).
 *
 * @param id the ID of the guest's wireframe that stands for the view: a `view`, or a `web` when [web] is given.
 * @param view the native view.
 * @param mask what the guest's markers around the view say about masking: true to mask, false to unmask, null for neither (rule 35).
 * @param ignore true when a marker of the guest's ignores the inputs inside the view (rule 35).
 * @param web not null for a web view to record: the pages of the first web view inside [view] are recorded with these options, and nothing else inside it is read (rule 42).
 */
@RRMobileGuestApi
public class GuestNativeView(
    public val id: Long,
    public val view: View,
    public val mask: Boolean? = null,
    public val ignore: Boolean = false,
    public val web: WebViewOptions? = null,
)

/** Where a guest joins the native recorder. */
@RRMobileGuestApi
public object GuestHost {
    /** Main thread. The guest is in every recording from now on, until it leaves. */
    public fun join(listener: GuestListener): Guest = Guests.join(listener)

    /**
     * Main thread. Runs [start], in which the guest's own code starts a recording: its meta event
     * then names [platform] and not `android` (rule 48). [appVersion] and [appBuild] win over
     * what the platform says, when given (rule 50).
     */
    public fun <T> starting(
        platform: String,
        appVersion: String?,
        appBuild: String?,
        start: () -> T,
    ): T {
        Guests.next = Guests.Description(platform, appVersion, appBuild)
        try {
            return start()
        } finally {
            Guests.next = null
        }
    }
}

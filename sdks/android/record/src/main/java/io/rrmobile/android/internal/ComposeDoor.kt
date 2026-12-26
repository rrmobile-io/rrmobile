package io.rrmobile.android.internal

import android.util.Log
import android.view.View
import android.webkit.WebView
import io.rrmobile.android.internal.recorder.Recorder
import io.rrmobile.android.internal.web.WebViewRegistry

/**
 * The one door between the walk of Android views ([TreeWalker]) and everything that reads
 * Compose. The recorder does not know Compose: the reader is in an artifact of its own,
 * `io.rrmobile.android:record-compose`, which an app with Compose screens adds (feature spec 007,
 * rule 40). The view walk knows this interface, and the class behind it is made by the
 * [ComposeReader] of that artifact, when the app has it.
 */
@RRMobileInternalApi
public interface ComposeDoor {
    /**
     * True while a native view is read that a marker of its guest's ignores: every input inside
     * it is ignored (feature spec 012, rule 35).
     */
    public var ignoreInside: Boolean

    /** True for the Android view that hosts a Compose tree. */
    public fun isRoot(view: View): Boolean

    /**
     * The wireframes of the Compose tree that [root] hosts, for the place of [root] in the view
     * around it: [x] and [y] are that place in pixels. [inherited] is what the views around it
     * say about masking (feature spec 007, rule 3).
     */
    public fun root(
        root: View,
        x: Float,
        y: Float,
        inherited: Int,
    ): Wireframe?

    /** Notes every recorded web view inside the Compose tree of [root], which is blocked, as blocked. */
    public fun blockWebViews(root: View)

    /**
     * Whether the point ([x], [y]), in pixels of the window, lies in [box], the [Wireframe.box] of
     * a wireframe that the Compose walk made.
     */
    public fun contains(
        box: Any,
        x: Float,
        y: Float,
    ): Boolean

    /** A reading of the whole UI begins. */
    public fun begin()

    /** The reading is over: what was kept for views it did not reach is let go. */
    public fun end()
}

/** The way back through the door: what the Compose walk asks of the walk of Android views. */
@RRMobileInternalApi
public interface ViewWalk {
    /** The option `maxDrawingLength`: a drawing with more path data than this is left out. */
    public val maxDrawingLength: Int

    /**
     * Records [view], an Android view that a composable shows, and everything inside it, by the
     * rules for views (feature spec 007, rule 2). [x] and [y] are where it is drawn in the box of
     * the wireframe around it, in pixels. [inherited] is what the composables around it say about
     * masking (rule 3), and [identifier] the composable's own, for a view that has none.
     */
    public fun view(
        view: View,
        x: Float,
        y: Float,
        inherited: Int,
        identifier: String?,
    ): Wireframe?

    /** Notes every recorded web view inside [view], which is blocked, as blocked. */
    public fun blockWebViews(view: View)
}

/**
 * What the artifact `record-compose` gives the recorder: the maker of the door. The recorder
 * finds the one class that implements it by name, [ComposeReader.CLASS_NAME], and makes it once.
 */
@RRMobileInternalApi
public interface ComposeReader {
    /**
     * The version of the recorder this reader was built with, [RECORD_VERSION] as its build read
     * it. The recorder uses a reader of its own version only.
     */
    public val version: String

    /**
     * The door for one recording. [ids], [density] and [rules] are the recording's own, [views]
     * is the way back to the walk of views, and [webViews] is where the recorded web views of a
     * reading are noted, with whether each one is blocked.
     */
    public fun door(
        ids: IdRegistry,
        density: Float,
        rules: PrivacyRules,
        views: ViewWalk,
        webViews: MutableMap<WebView, Boolean>,
    ): ComposeDoor

    @RRMobileInternalApi
    public companion object {
        /** The class of `record-compose` that implements this interface. Its keep rule is in that artifact. */
        public const val CLASS_NAME: String = "io.rrmobile.android.compose.internal.Reader"
    }
}

/**
 * The recorder's version. It is a constant, so the build of `record-compose` copies the value it
 * was built with into [ComposeReader.version].
 */
@RRMobileInternalApi
public const val RECORD_VERSION: String = Recorder.SDK_VERSION

/** Stops recording the pages of [webView], if they are recorded: for `RecordedWebView` of `record-compose`. */
@RRMobileInternalApi
public fun stopWebView(webView: WebView): Unit = WebViewRegistry.stop(webView)

/** Whether the pages of [webView] are recorded: it is then a `web` wireframe. */
@RRMobileInternalApi
public fun isWebViewRecorded(webView: WebView): Boolean = WebViewRegistry.isRecorded(webView)

/** Whether the pages of any web view are recorded. */
@RRMobileInternalApi
public fun isRecordingAnyWebView(): Boolean = WebViewRegistry.isRecordingAny()

/** Which toolkits the app has, found out once (feature spec 007, rule 40). */
internal object Toolkits {
    /** The class that hosts a Compose tree. consumer-rules.pro keeps its name in a shrunk app. */
    const val COMPOSE_VIEW = "androidx.compose.ui.platform.AndroidComposeView"

    /**
     * The reader of `record-compose`, and null in an app that does not have that artifact, or has
     * it in another version than the recorder's. The class is looked up by name.
     */
    val composeReader: ComposeReader? by lazy {
        val reader =
            try {
                Class
                    .forName(ComposeReader.CLASS_NAME, true, Toolkits::class.java.classLoader)
                    .getDeclaredConstructor()
                    .newInstance() as ComposeReader
            } catch (_: Throwable) {
                null
            }
        if (reader != null && reader.version != Recorder.SDK_VERSION) {
            otherVersion = reader.version
            null
        } else {
            reader
        }
    }

    /** The reader's version, when the app has one of another version than the recorder's. */
    private var otherVersion: String? = null

    private var warned = false

    /**
     * Says once that a Compose screen is on the screen and nothing reads it (rule 40), and what
     * to do about it. Main thread only, as the reading that calls it.
     */
    fun warnNoReader() {
        if (warned) return
        warned = true
        val reader = composeReader
        val other = otherVersion
        val why =
            when {
                other != null -> {
                    "io.rrmobile.android:record-compose is version $other and io.rrmobile.android:record is " +
                        "${Recorder.SDK_VERSION}. Use the same version of both"
                }

                reader != null -> {
                    return // The reader is there and could not start, which warnUnreadable said.
                }

                else -> {
                    "Add io.rrmobile.android:record-compose to the app, in version ${Recorder.SDK_VERSION},"
                }
            }
        Log.w("rrmobile", "A Compose screen is recorded as a placeholder. $why to record what it shows.")
    }

    private var warnedUnreadable = false

    /** Says once that the reader is in the app and could not start, as with a Compose it cannot read. */
    fun warnUnreadable(error: Throwable) {
        if (warnedUnreadable) return
        warnedUnreadable = true
        Log
            .w(
                "rrmobile",
                "Compose screens are recorded as placeholders: the reader of io.rrmobile.android:record-compose could not start.",
                error,
            )
    }
}

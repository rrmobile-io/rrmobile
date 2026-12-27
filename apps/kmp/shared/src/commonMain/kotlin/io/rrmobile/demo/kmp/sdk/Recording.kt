package io.rrmobile.demo.kmp.sdk

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.coil.RRMobileCoil

enum class RecordingStatus(val label: String) {
    Recording("Recording"),
    Paused("Paused"),
    Stopped("Stopped"),
}

/** One line of the live event log (SDK-05). */
data class LoggedEvent(val sequenceId: Long?, val millis: Long, val kind: String, val bytes: Int)

/**
 * What one target does to start and stop a recording. Each target's entry point gives its own to
 * [Recording.recorder]: that is the one place per target where the SDK's `record()` will be
 * called. The SDK's `record()` takes other arguments on each target, so shared code never calls it.
 */
interface PlatformRecorder {
    /** Starts recording, or carries on with a paused recording. Returns the recording's ID, or null when nothing started. */
    fun start(): String?

    /** Stops recording. With [reset] the next start begins a new recording. */
    fun stop(reset: Boolean)

    /** Where the session is kept as a file of one event per line, or null when there is none. */
    fun export(): String? = null

    /** Where this target sends its events, when it is not [Recording.defaultServerUrl]. */
    val serverUrl: String? get() = null

    /**
     * Adds to the recording's metadata through the SDK's uploader, whose `addMeta` each target
     * reaches its own way. Nothing happens on a target that sends no recording.
     */
    fun addMeta(payload: Map<String, Any>) {}
}

/**
 * The one place where shared code talks to the SDK. Everything else in the app either calls this
 * object or puts one of the markers of Markers.kt on a view.
 *
 * Every target gives a [recorder]: on Android the SDK hands every call to the Android SDK, on the
 * desktop it records itself, on the web rrweb records the page and the SDK adds the Compose
 * canvas to rrweb's recording, and on iOS the SDK starts the iOS SDK, which records the native
 * views and, for now, no Compose screen. The SDK's shared calls below (the screen name, custom
 * events, annotations, a full snapshot) reach the recording on each.
 */
object Recording {
    /**
     * The collector service of this repo, on the development machine, unless the build named
     * another with the Gradle property `COLLECTOR_URL`.
     */
    const val COLLECTOR_URL = BuildSettings.COLLECTOR_URL

    val defaultServerUrl: String = "$COLLECTOR_URL/recordings/{recordingId}/events/ws"

    /** Where this target's events go, shown in the catalog (SDK-01). */
    val serverUrl: String get() = recorder?.serverUrl ?: defaultServerUrl

    /** The real website of PLC-10, loaded from the network. */
    const val WEBSITE = "https://www.rrmobile.io"

    /** Set by a target's entry point. Null where the SDK does not record yet. */
    var recorder: PlatformRecorder? = null

    /** True once a target can record. */
    val available: Boolean get() = recorder != null

    var status by mutableStateOf(RecordingStatus.Stopped)
        private set
    var recordingId by mutableStateOf<String?>(null)
        private set
    var lastError by mutableStateOf<String?>(null)
        private set

    /** Changes with every event. A view that shows it must be blocked, or it records itself. */
    var log by mutableStateOf<List<LoggedEvent>>(emptyList())
        private set

    var events: Long = 0
        private set
    var bytes: Long = 0
        private set

    private var screenName: String? = null

    init {
        // The SDK's Coil module reads the address of each picture Coil loads, where the SDK reads
        // the screen itself: on iOS, the desktop and the web. Nothing of the SDK starts by itself.
        RRMobileCoil.install()
    }
    private var customEvents = 0
    private var markers = 0

    /** Starts recording, or carries on with a paused recording. */
    fun start() {
        val recorder = recorder
        if (recorder == null) {
            lastError = "sdks/kmp does not record on this target yet"
            return
        }
        recordingId = recorder.start()
        status = RecordingStatus.Recording
        lastError = null
        // A recording that starts anew does not know the screen the app is on.
        screenName?.let { RRMobile.setScreenName(it) }
    }

    /** Stops recording for now. [start] carries on with the same recording (SDK-01). */
    fun pause() {
        if (status != RecordingStatus.Recording) return
        recorder?.stop(reset = false)
        status = RecordingStatus.Paused
    }

    /** Ends the recording. The next [start] begins a new one (SDK-01). */
    fun stop() {
        if (status == RecordingStatus.Stopped) return
        recorder?.stop(reset = true)
        status = RecordingStatus.Stopped
    }

    /**
     * The SDK's helpers of ScreenNames.kt name the screens. The app keeps the last name too: a
     * recording that starts anew is told it, and the demo event carries it.
     */
    fun noteScreen(name: String) {
        screenName = name
    }

    /**
     * Joins the recording to a demo of www.rrmobile.io (DemoMode.kt): the token goes into the
     * recording's metadata as `demo`, and the website finds the visitor's replay by it. The token
     * is not written to the log the app shows.
     */
    fun joinDemo(token: String) {
        recorder?.addMeta(mapOf("demo" to token))
    }

    /** A custom event from somewhere in the app, such as the shop. */
    fun event(tag: String, payload: Map<String, Any> = emptyMap()) {
        RRMobile.addCustomEvent(tag, payload)
    }

    /** The custom event of the SDK controls (SDK-04). Returns its number. */
    fun sendDemoEvent(): Int {
        customEvents++
        event("demo-event", mapOf("count" to customEvents, "screen" to (screenName ?: "")))
        return customEvents
    }

    /** A timeline marker, which a player shows on its timeline. Returns its number. */
    fun addMarker(): Int {
        markers++
        RRMobile.addAnnotation(Annotation.TimelineMarker("Marker $markers"))
        return markers
    }

    fun takeFullSnapshot() {
        RRMobile.takeFullSnapshot()
    }

    /** A target's recorder says here that the SDK handed it an event, for the counters and the log (SDK-05). */
    fun emitted(kind: String, millis: Long, size: Int) {
        events++
        bytes += size
        log = (log + LoggedEvent(events, millis, kind, size)).takeLast(LOG_LINES)
    }

    private const val LOG_LINES = 50

    /**
     * Saves the session as a file of one event per line, which is what the converter reads
     * (SDK-06). Returns where the file is, or null when nothing was recorded.
     */
    fun export(): String? = recorder?.export()
}

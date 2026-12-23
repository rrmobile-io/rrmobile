package io.rrmobile.demo.kmp.sdk

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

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
}

/**
 * The one place where shared code talks to the SDK. Everything else in the app either calls this
 * object or puts one of the markers of Markers.kt on a view.
 *
 * sdks/kmp does not exist yet. Until it does, no target gives a [recorder], nothing is recorded,
 * and the SDK section of the catalog says so. The calls that will be shared in the SDK
 * (the screen name, custom events, annotations, a full snapshot) are marked below.
 */
object Recording {
    /** The collector service of this repo, on the development machine. */
    const val COLLECTOR_URL = "http://localhost:4100"

    val serverUrl: String = "$COLLECTOR_URL/recordings/{recordingId}/events/ws"

    /** The real website of PLC-10, loaded from the network. */
    const val WEBSITE = "https://example.com"

    /** Set by a target's entry point. Null while the SDK does not exist. */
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
    private var customEvents = 0
    private var markers = 0

    /** Starts recording, or carries on with a paused recording. */
    fun start() {
        val recorder = recorder
        if (recorder == null) {
            lastError = "No SDK yet: sdks/kmp is not built"
            return
        }
        recordingId = recorder.start()
        status = RecordingStatus.Recording
        lastError = null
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
     * Names the screen the user is on. The app shows many screens in one window, so without this
     * every one of them would carry the same name.
     */
    fun screen(name: String) {
        screenName = name
        // The SDK's setScreenName(name) goes here.
    }

    /** A custom event from somewhere in the app, such as the shop. */
    @Suppress("UNUSED_PARAMETER")
    fun event(tag: String, payload: Map<String, Any> = emptyMap()) {
        // The SDK's addCustomEvent(tag, payload) goes here.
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
        // The SDK's addAnnotation(Annotation.TimelineMarker("Marker $markers")) goes here.
        return markers
    }

    fun takeFullSnapshot() {
        // The SDK's takeFullSnapshot() goes here.
    }

    /**
     * Saves the session as a file of one event per line, which is what the converter reads
     * (SDK-06). Returns where the file is, or null when nothing was recorded.
     */
    fun export(): String? = null
}

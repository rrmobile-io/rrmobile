package io.rrmobile.demo.sdk

import android.app.Application
import android.content.Context
import android.util.Log
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import io.rrmobile.android.Annotation
import io.rrmobile.android.Event
import io.rrmobile.android.RRMobile
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.WebViewOptions
import io.rrmobile.demo.BuildConfig
import io.rrmobile.android.uploader.RRMobileUploader
import io.rrmobile.android.uploader.UploaderOptions
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.atomic.AtomicLong

enum class RecordingStatus(val label: String) {
    Recording("Recording"),
    Paused("Paused"),
    Stopped("Stopped"),
}

/** One line of the live event log (SDK-05). */
data class LoggedEvent(val sequenceId: Long?, val millis: Long, val kind: String, val bytes: Int)

/**
 * The one place where this app talks to the SDK. Everything else in the app either calls this
 * object or puts one of the SDK's markers on a view.
 *
 * The app records through the uploader, which sends each recording to the collector service
 * of this repo. The uploader also hands every event to [emitted], which feeds the SDK section
 * of the catalog: the counters, the live log (SDK-05) and the session file (SDK-06).
 */
object Recording {
    private const val TAG = "rrmobile-app"

    /** The main activity, as the owner of a screen name. */
    private const val MAIN = "main"
    private const val LOG_LINES = 40

    /** Made up. The collector service stores which key a recording used and does not check it. */
    private const val PUBLIC_API_KEY = "public_key_android_compose"

    val serverUrl: String = BuildConfig.COLLECTOR_URL + "/recordings/{recordingId}/events/ws"

    /** The origin of the bundled pages, which WebViewAssetLoader serves (PLC-03). */
    const val PAGE_ORIGIN = "https://appassets.androidplatform.net"

    /** A second origin for the frame inside the page, so the frame runs its own rrweb. */
    const val FRAME_ORIGIN = "https://frame.appassets.androidplatform.net"

    /** For the web view whose pages are recorded (PLC-03): pages and frames of these origins only. */
    val webViewOptions = WebViewOptions(allowedOrigins = setOf(PAGE_ORIGIN, FRAME_ORIGIN))

    /** The real website of PLC-10, loaded from the network. */
    const val WEBSITE = "https://example.com"

    /** For the web view of PLC-10: example.com only, so a page of any other site is not recorded. */
    val websiteOptions = WebViewOptions(allowedOrigins = setOf(WEBSITE))

    var status by mutableStateOf(RecordingStatus.Stopped)
        private set
    var recordingId by mutableStateOf<String?>(null)
        private set
    var lastError by mutableStateOf<String?>(null)
        private set

    /** Changes with every event. A view that shows it must be blocked, or it records itself. */
    var log by mutableStateOf<List<LoggedEvent>>(emptyList())
        private set

    private val eventCount = AtomicLong()
    private val byteCount = AtomicLong()
    val events: Long get() = eventCount.get()
    val bytes: Long get() = byteCount.get()

    private var application: Application? = null
    private var screenName: String? = null

    /** The last screen name of each activity, by the name the activity goes by here. */
    private val screenNames = HashMap<String, String>()
    private val fileLock = Any()
    private var sessionFile: File? = null
    private var sessionStream: FileOutputStream? = null
    private var firstTimestamp = 0L
    private var customEvents = 0
    private var markers = 0

    /** Starts recording, or carries on with a paused recording. Main thread. */
    fun start(application: Application) {
        this.application = application
        val resuming = status == RecordingStatus.Paused
        val options = UploaderOptions(
            serverUrl = serverUrl,
            publicApiKey = PUBLIC_API_KEY,
            meta = mapOf("app" to "android", "appVersion" to BuildConfig.VERSION_NAME),
            record = RecordOptions(
                errorHandler = { error ->
                    Log.w(TAG, "The SDK reported an error", error)
                    lastError = error.message ?: error.javaClass.simpleName
                },
                // A signed image address carries a token (GFX-04). Only the part before the
                // query string is recorded.
                transformImageUrlFn = { url, _ -> url.substringBefore('?') },
            ),
            emit = ::emitted,
        )
        // A recorder that starts in the middle of the app does not know which screen this is.
        screenName?.let(RRMobile::setScreenName)
        RRMobileUploader.start(application, options)
        val id = RRMobileUploader.getRecordingId()
        if (!resuming || id != recordingId) openSessionFile(application, id)
        recordingId = id
        status = RecordingStatus.Recording
        lastError = null
    }

    /**
     * Puts the website demo's token in the recording's metadata, as `demo`, starting a recording
     * first if none is running ([DemoMode]). The collector serves a demo replay by its token only.
     */
    fun joinDemo(token: String) {
        if (status != RecordingStatus.Recording) application?.let(::start)
        RRMobileUploader.addMeta(mapOf("demo" to token))
    }

    /** Stops recording for now. [start] carries on with the same recording (SDK-01). */
    fun pause() {
        if (status != RecordingStatus.Recording) return
        RRMobileUploader.stop(resetRecordingId = false)
        status = RecordingStatus.Paused
    }

    /** Ends the recording. The next [start] begins a new one (SDK-01). */
    fun stop() {
        if (status == RecordingStatus.Stopped) return
        RRMobileUploader.stop(resetRecordingId = true)
        status = RecordingStatus.Stopped
        synchronized(fileLock) {
            sessionStream?.close()
            sessionStream = null
        }
    }

    /**
     * Names the screen the user is on. An activity of the app shows many screens, so without
     * this every one of them would carry the activity's name.
     *
     * [owner] says which activity the screen is in: the main activity, or one of the Views
     * side's. Each keeps its own last name, for [screenReturned].
     */
    fun screen(name: String, owner: String = MAIN) {
        screenNames[owner] = name
        screenName = name
        RRMobile.setScreenName(name)
    }

    /** The activity [owner] is in front again. Another activity in between took the screen name. */
    fun screenReturned(owner: String = MAIN) {
        val name = screenNames[owner] ?: return
        screenName = name
        RRMobile.setScreenName(name)
    }

    /** A custom event from somewhere in the app, such as the shop. */
    fun event(tag: String, payload: Map<String, Any> = emptyMap()) {
        RRMobileUploader.addCustomEvent(tag, payload)
    }

    /** The custom event of the SDK controls (SDK-04). Returns its number. */
    fun sendDemoEvent(): Int {
        customEvents++
        RRMobileUploader.addCustomEvent("demo-event", mapOf("count" to customEvents, "screen" to (screenName ?: "")))
        return customEvents
    }

    /** A timeline marker, which a player shows on its timeline. Returns its number. */
    fun addMarker(): Int {
        markers++
        RRMobileUploader.addAnnotation(Annotation.TimelineMarker("Marker $markers"))
        return markers
    }

    fun takeFullSnapshot() = RRMobile.takeFullSnapshot()

    /**
     * Copies the session file to the app's external files folder, where `adb pull` can reach it
     * (SDK-06). The file holds one wireframe-format event per line, which is what the converter
     * reads. Returns the copy, or null when nothing was recorded.
     */
    fun export(context: Context): File? {
        val source = sessionFile ?: return null
        val folder = context.getExternalFilesDir(null) ?: return null
        synchronized(fileLock) {
            sessionStream?.flush()
            if (!source.exists() || source.length() == 0L) return null
            return source.copyTo(File(folder, source.name), overwrite = true)
        }
    }

    private fun openSessionFile(application: Application, id: String) {
        synchronized(fileLock) {
            sessionStream?.close()
            val file = File(application.cacheDir, "rrmobile-session-$id.ndjson")
            sessionFile = file
            sessionStream = FileOutputStream(file, false)
        }
        eventCount.set(0)
        byteCount.set(0)
        firstTimestamp = 0
        log = emptyList()
    }

    /** Called by the uploader for every event, on the SDK's background thread. */
    private fun emitted(event: Event, isCheckout: Boolean, sequenceId: Long?) {
        val json = event.toJson()
        // The uploader began a new recording by itself, after a long time in the background.
        if (sequenceId == 0L) {
            val id = RRMobileUploader.getRecordingId()
            if (id != recordingId) {
                application?.let { openSessionFile(it, id) }
                recordingId = id
            }
        }
        eventCount.incrementAndGet()
        byteCount.addAndGet(json.length.toLong())
        synchronized(fileLock) {
            sessionStream?.let {
                it.write(json.toByteArray())
                it.write('\n'.code)
            }
        }
        if (firstTimestamp == 0L) firstTimestamp = event.timestamp
        val line = LoggedEvent(sequenceId, event.timestamp - firstTimestamp, kind(event, isCheckout), json.length)
        log = (log + line).takeLast(LOG_LINES)
    }

    /** A short name for an event, from the numbers in specs/format/events.md. */
    private fun kind(event: Event, isCheckout: Boolean): String {
        val name = when (event.type) {
            2 -> "Full snapshot"
            3 -> when (event.data["source"]) {
                0 -> "UI change"
                2 -> "Touch"
                3 -> "Scroll"
                4 -> "Window resize"
                5 -> "Input"
                6 -> "Touch move"
                else -> "Incremental ${event.data["source"]}"
            }
            4 -> "Meta: ${event.data["href"] ?: ""}"
            5 -> "Custom: ${event.data["tag"]}"
            6 -> "Plugin: ${event.data["plugin"]}"
            8 -> "Annotation"
            else -> "Type ${event.type}"
        }
        return if (isCheckout) "$name (checkout)" else name
    }
}

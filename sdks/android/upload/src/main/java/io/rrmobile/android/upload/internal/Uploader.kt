package io.rrmobile.android.upload.internal

import io.rrmobile.android.Annotation
import io.rrmobile.android.Event
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.internal.RECORD_VERSION
import io.rrmobile.android.internal.RRMobileInternalApi
import io.rrmobile.android.upload.UploadOptions
import okhttp3.OkHttpClient
import java.util.UUID
import java.util.concurrent.ScheduledExecutorService

/** The recorder, as the uploader uses it. Tests put a made-up recorder behind it. */
internal interface RecorderPort {
    /** Starts a recording and returns what stops it. */
    fun record(
        options: RecordOptions,
        emit: (event: Event, isCheckout: Boolean) -> Unit,
    ): () -> Unit

    fun addCustomEvent(
        tag: String,
        payload: Any?,
    )

    fun addAnnotation(annotation: Annotation)

    fun takeFullSnapshot()
}

/** What the uploader reads from the app and the device. */
internal class Platform(
    /** The application ID. */
    val appId: String,
    /** The app's first locale, such as `en-US`. */
    val language: () -> String?,
    /** `visitor`, `timezone`, `screenWidth`, `screenHeight` and `devicePixelRatio`. Read only with `includePii`. */
    val personal: () -> Map<String, Any>,
)

/**
 * Wraps the recorder: owns the recording ID, numbers the events and hands them to a
 * [Transport]. The behavior is defined in specs/api/uploader.md.
 */
internal class Uploader(
    private val recorder: RecorderPort,
    private val client: () -> OkHttpClient,
    private val timer: ScheduledExecutorService,
    private val timing: Timing = Timing(),
    private val now: () -> Long = System::currentTimeMillis,
    private val log: (message: String, error: Throwable?) -> Unit,
) {
    /** One `start`, until the `stop` that ends it. */
    private class Run(
        val options: UploadOptions,
        val platform: Platform,
    ) {
        lateinit var transport: Transport
        lateinit var recordingMeta: Event
        var stopRecorder: (() -> Unit)? = null

        /** The recorder emitted an event to the current recording. */
        var emitted = false

        /** The recorder emitted its first full snapshot. */
        var ready = false
        var backgroundedAt: Long? = null
    }

    private class Numbered(
        val event: Event,
        val isCheckout: Boolean,
        val sequenceId: Long?,
    )

    private val lock = Any()
    private var recordingId: String? = null
    private var nextSequenceId = 0L
    private var run: Run? = null

    /** Custom events and annotations added before the recorder's first full snapshot. */
    private val waiting = ArrayList<Event>()

    /** True from the app's `stop` until the next `start`. A call made then is not kept. */
    private var stopped = false

    fun start(
        options: UploadOptions,
        platform: Platform,
    ) {
        problem(options)?.let {
            report(options, IllegalArgumentException(it))
            return
        }
        stop(resetRecordingId = false, keepWaiting = true)
        val run = Run(options, platform)
        synchronized(lock) {
            if (!open(run, now())) {
                report(options, IllegalArgumentException("serverUrl is not an http, https, ws or wss URL: ${options.serverUrl}"))
                return
            }
            this.run = run
            stopped = false
        }
        val stopRecorder = recorder.record(options.record) { event, isCheckout -> emitted(run, event, isCheckout) }
        val stale =
            synchronized(lock) {
                run.stopRecorder = stopRecorder
                this.run !== run
            }
        // stop was called while the recorder was starting.
        if (stale) stopRecorder()
    }

    fun stop(resetRecordingId: Boolean) {
        stop(resetRecordingId, keepWaiting = false)
        synchronized(lock) { stopped = true }
    }

    /** Keeps a call made before the recording is ready. Called with the lock held. */
    private fun keep(event: Event) {
        if (stopped) return
        while (waiting.size >= MOST_WAITING) waiting.removeAt(0)
        waiting += event
    }

    private fun stop(
        resetRecordingId: Boolean,
        keepWaiting: Boolean,
    ) {
        val run =
            synchronized(lock) {
                if (!keepWaiting) waiting.clear()
                run.also { run = null }
            }
        // Outside the lock: the recorder waits here for an emit that is running, and that emit takes the lock.
        run?.stopRecorder?.invoke()
        synchronized(lock) {
            if (run != null) {
                val tag = if (resetRecordingId) "close-permanent" else "close-temporary"
                run.transport.close(if (run.emitted) outgoing(custom(tag, emptyMap<String, Any>(), now()), number()) else null)
            }
            if (resetRecordingId) forget()
        }
    }

    fun getRecordingId(): String = synchronized(lock) { recordingId() }

    fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        synchronized(lock) {
            if (run?.ready != true) {
                keep(custom(tag, copy(payload), now()))
                return
            }
        }
        recorder.addCustomEvent(tag, payload)
    }

    fun addAnnotation(annotation: Annotation) {
        synchronized(lock) {
            if (run?.ready != true) {
                val data =
                    when (annotation) {
                        is Annotation.Caption -> {
                            linkedMapOf<String, Any?>("type" to "caption").also { map ->
                                annotation.text?.let { map["text"] = it }
                            }
                        }

                        // A timeline marker with no text is ignored, as the recorder ignores it.
                        is Annotation.TimelineMarker -> {
                            if (annotation.text.isEmpty()) {
                                return
                            } else {
                                linkedMapOf<String, Any?>(
                                    "type" to "timelineMarker",
                                    "text" to annotation.text,
                                )
                            }
                        }
                    }
                keep(Event(EVENT_ANNOTATION, data, now()))
                return
            }
        }
        recorder.addAnnotation(annotation)
    }

    /** The recorder's emit. Called for one event at a time, in order. */
    private fun emitted(
        run: Run,
        event: Event,
        isCheckout: Boolean,
    ) {
        val out = ArrayList<Numbered>()
        synchronized(lock) {
            if (this.run !== run) return
            val state = lifecycle(event)
            if (state == "background") run.backgroundedAt = event.timestamp
            if (state == "foreground") {
                val since = run.backgroundedAt
                run.backgroundedAt = null
                if (since != null && event.timestamp - since > run.options.sessionTimeout) {
                    // The old recording ended when the app left. A new one starts with this event.
                    run.transport
                        .close(if (run.emitted) outgoing(custom("close-permanent", emptyMap<String, Any>(), since), number()) else null)
                    forget()
                    open(run, event.timestamp)
                }
                run.transport.foreground()
            }

            out += send(run, event, isCheckout)
            if (state == "background") run.transport.background()

            if (event.type == EVENT_FULL_SNAPSHOT && !run.ready) {
                run.ready = true
                for (kept in waiting) out += send(run, kept, false)
                waiting.clear()
            }
        }
        val emit = run.options.emit ?: return
        for (item in out) {
            try {
                emit(item.event, item.isCheckout, item.sequenceId)
            } catch (error: Throwable) {
                report(run.options, error)
            }
        }
    }

    // Everything below runs with the lock held, except `report`.

    private fun send(
        run: Run,
        event: Event,
        isCheckout: Boolean,
    ): Numbered {
        if (!run.emitted) {
            // Metadata is the first thing a backend sees of a recording, and nothing is sent before the recorder emits.
            run.emitted = true
            run.transport.send(outgoing(run.recordingMeta, null))
        }
        val sequenceId = if (isRecordingMeta(event)) null else number()
        run.transport.send(outgoing(event, sequenceId))
        return Numbered(event, isCheckout, sequenceId)
    }

    /** Gives [run] a transport for the current recording ID. False when `serverUrl` is not a URL. */
    private fun open(
        run: Run,
        timestamp: Long,
    ): Boolean {
        val options = run.options
        val id = recordingId()
        val addresses = Addresses.of(options.serverUrl, id, options.publicApiKey) ?: return false
        run.transport =
            Transport(
                client(),
                options.allowedRedirects,
                addresses,
                options.publicApiKey,
                options.maxQueueBytes,
                timing,
                timer,
                log,
                onLoss = {
                    report(
                        options,
                        IllegalStateException(
                            "The upload queue holds ${options.maxQueueBytes} bytes. Events are dropped until it has been sent.",
                        ),
                    )
                },
                onRoom = {
                    try {
                        recorder.takeFullSnapshot()
                    } catch (error: Throwable) {
                        report(options, error)
                    }
                },
            )
        run.emitted = false

        val payload = linkedMapOf<String, Any?>("domain" to run.platform.appId, "includePii" to options.record.includePii)
        if (!addresses.idInAddress) payload["recordingId"] = id
        // In the order of the spec's table: the language comes after the time zone.
        val personal = if (options.record.includePii) run.platform.personal() else emptyMap()
        for (name in listOf("visitor", "timezone")) personal[name]?.let { payload[name] = it }
        run.platform.language()?.let { payload["language"] = it }
        for ((name, value) in personal) if (name !in payload) payload[name] = value
        payload.putAll(options.meta)
        // The last two are the uploader's to say, whatever the meta option holds, and keep their place.
        payload.remove("recordVersion")
        payload["recordVersion"] = VERSION
        // A backend converts by it.
        payload.remove("eventFormat")
        payload["eventFormat"] = EVENT_FORMAT
        run.recordingMeta = custom("recording-meta", payload, timestamp)
        return true
    }

    private fun recordingId(): String = recordingId ?: UUID.randomUUID().toString().also { recordingId = it }

    private fun forget() {
        recordingId = null
        nextSequenceId = 0
    }

    private fun number(): Long = nextSequenceId++

    private fun outgoing(
        event: Event,
        sequenceId: Long?,
    ): Outgoing {
        val json = event.toJson()
        return Outgoing(
            json = if (sequenceId == null) json else json.substring(0, json.length - 1) + ",\"sequenceId\":" + sequenceId + "}",
            isRecordingMeta = isRecordingMeta(event),
            isMeta = event.type == EVENT_META,
        )
    }

    private fun report(
        options: UploadOptions,
        error: Throwable,
    ) {
        try {
            options.record.errorHandler?.invoke(error) ?: log("rrmobile uploader", error)
        } catch (_: Throwable) {
            // An error handler that throws must not reach the app.
        }
    }

    companion object {
        /** The recorder's version: the two have one version number (decision 0014). */
        @OptIn(RRMobileInternalApi::class)
        const val VERSION = RECORD_VERSION

        /** What the events are, for the backend: this uploader sends the wireframe format. */
        const val EVENT_FORMAT = "wireframe"

        /** The most calls that are kept before the recording is ready. The oldest goes first. */
        const val MOST_WAITING = 1000

        private const val EVENT_FULL_SNAPSHOT = 2
        private const val EVENT_META = 4
        private const val EVENT_CUSTOM = 5
        private const val EVENT_PLUGIN = 6
        private const val EVENT_ANNOTATION = 8

        private fun custom(
            tag: String,
            payload: Any?,
            timestamp: Long,
        ) = Event(EVENT_CUSTOM, linkedMapOf("tag" to tag, "payload" to payload), timestamp)

        private fun isRecordingMeta(event: Event) = event.type == EVENT_CUSTOM && event.data["tag"] == "recording-meta"

        /** `background` or `foreground` for one of the recorder's lifecycle events. */
        private fun lifecycle(event: Event): String? {
            if (event.type != EVENT_PLUGIN || event.data["plugin"] != "rrmobile/lifecycle@1") return null
            return (event.data["payload"] as? Map<*, *>)?.get("state") as? String
        }

        /** A payload as it is now, so a later change by the app does not reach an event that is still waiting. */
        private fun copy(value: Any?): Any? =
            when (value) {
                is Map<*, *> -> LinkedHashMap<String, Any?>().also { map -> for ((key, item) in value) map[key.toString()] = copy(item) }
                is Iterable<*> -> value.map { copy(it) }
                else -> value
            }

        /** What is wrong with [options], or null. */
        private fun problem(options: UploadOptions): String? =
            when {
                options.sessionTimeout < 0 -> {
                    "sessionTimeout must be 0 or more, but is ${options.sessionTimeout}"
                }

                options.maxQueueBytes <= 0 -> {
                    "maxQueueBytes must be more than 0, but is ${options.maxQueueBytes}"
                }

                options.meta.values.any { it !is String && it !is Number && it !is Boolean } -> {
                    "meta values must be strings, numbers or booleans"
                }

                else -> {
                    null
                }
            }
    }
}

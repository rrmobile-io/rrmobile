package io.rrmobile.kmp.upload.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.Events
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.upload.AllowedRedirects
import io.rrmobile.kmp.upload.UploadOptions
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.getAndUpdate
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlin.concurrent.Volatile
import kotlin.time.Clock
import kotlin.time.ExperimentalTime
import kotlin.uuid.ExperimentalUuidApi
import kotlin.uuid.Uuid

/** The recorder's calls of a running recording, as the uploader uses them. Tests put a made-up recorder behind it. */
internal interface RecorderPort {
    fun addCustomEvent(
        tag: String,
        payload: Any?,
    )

    fun addAnnotation(annotation: Annotation)

    fun takeFullSnapshot()
}

/** What the uploader reads from the app and the machine. */
internal class Platform(
    /** The user's first language, such as `en-US`. */
    val language: () -> String?,
    /** `visitor`, `timezone`, `screenWidth`, `screenHeight` and `devicePixelRatio`. Read only with `includePii`. */
    val personal: () -> Map<String, Any>,
)

/**
 * Wraps the recorder: owns the recording ID, numbers the events and hands them to a
 * [Transport]. The behavior is defined in specs/api/uploader.md.
 *
 * A call may come from any thread. It does the little that has to happen before it returns,
 * which is to stop the recorder and to settle the recording ID, and leaves the rest to the one
 * thread of [scope], in the order of the calls. So nothing here needs a lock.
 */
internal class Uploader(
    private val scope: CoroutineScope,
    private val network: (AllowedRedirects) -> Network,
    private val recorder: RecorderPort,
    private val timing: Timing = Timing(),
    private val now: () -> Long = ::systemTime,
    private val newId: () -> String = ::randomId,
    private val log: (message: String) -> Unit,
) {
    /** One `start`, until the `stop` that ends it. */
    private class Run(
        val options: UploadOptions,
        val platform: Platform,
        var recordingId: String,
    ) {
        var transport: Transport? = null
        var addresses: Addresses? = null
        var openedAt = 0L

        /** The recorder emitted an event to the current recording. */
        var emitted = false

        /** The recorder emitted its first full snapshot. */
        var ready = false
        var backgroundedAt: Long? = null

        /** `stop` was called for this run. Set on the caller's thread. */
        @Volatile
        var halted = false
    }

    private class Started(
        val run: Run,
        val stopRecorder: () -> Unit,
    )

    private sealed class Command {
        class Start(
            val run: Run,
            val at: Long,
        ) : Command()

        class Stop(
            val reset: Boolean,
            val keepWaiting: Boolean,
            val byApp: Boolean,
            val at: Long,
        ) : Command()

        class Emitted(
            val run: Run,
            val event: Event,
            val isCheckout: Boolean,
        ) : Command()

        class Custom(
            val tag: String,
            val payload: Any?,
            val at: Long,
        ) : Command()

        class Note(
            val annotation: Annotation,
            val at: Long,
        ) : Command()
    }

    // What a call settles before it returns.
    private val recordingId = MutableStateFlow<String?>(null)
    private val started = MutableStateFlow<Started?>(null)
    private val halts = MutableStateFlow(0)
    private val inbox = Channel<Command>(Channel.UNLIMITED)
    private val working = MutableStateFlow(false)

    // What the one thread owns.
    private var run: Run? = null
    private var nextSequenceId = 0L

    /** Custom events and annotations added before the recorder's first full snapshot. */
    private val waiting = ArrayList<Event>()

    /** True from the app's `stop` until the next `start`. A call made then is not kept. */
    private var stopped = false

    /** Starts the recorder with [record], which returns what stops it. */
    fun start(
        options: UploadOptions,
        platform: Platform,
        record: (options: RecordOptions, emit: (Event, Boolean) -> Unit) -> (() -> Unit),
    ) {
        problem(options)?.let {
            report(options, IllegalArgumentException(it))
            return
        }
        halt(reset = false, keepWaiting = true, byApp = false)
        val mark = halts.value
        val run = Run(options, platform, getRecordingId())
        post(Command.Start(run, now()))
        val stopRecorder =
            try {
                record(options.record) { event, isCheckout -> post(Command.Emitted(run, event, isCheckout)) }
            } catch (error: Throwable) {
                report(options, error)
                halt(reset = false, keepWaiting = true, byApp = false)
                return
            }
        val handle = Started(run, stopRecorder)
        started.value = handle
        // stop was called on another thread while the recorder was starting.
        if (halts.value != mark && started.compareAndSet(handle, null)) stopRecorder()
    }

    fun stop(resetRecordingId: Boolean) = halt(resetRecordingId, keepWaiting = false, byApp = true)

    fun getRecordingId(): String {
        while (true) {
            recordingId.value?.let { return it }
            val fresh = newId()
            if (recordingId.compareAndSet(null, fresh)) return fresh
        }
    }

    fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        // A payload as it is now, so a later change by the app does not reach an event that is still waiting.
        post(Command.Custom(tag, copy(payload), now()))
    }

    fun addAnnotation(annotation: Annotation) {
        post(Command.Note(annotation, now()))
    }

    private fun halt(
        reset: Boolean,
        keepWaiting: Boolean,
        byApp: Boolean,
    ) {
        halts.update { it + 1 }
        val was = started.getAndUpdate { null }
        if (was != null) {
            was.run.halted = true
            // On the caller's thread: after `stop` returns the recorder records nothing.
            try {
                was.stopRecorder()
            } catch (error: Throwable) {
                report(was.run.options, error)
            }
        }
        post(Command.Stop(reset, keepWaiting, byApp, now()))
        if (reset) recordingId.value = null
    }

    private fun post(command: Command) {
        if (working.compareAndSet(false, true)) {
            scope.launch {
                for (next in inbox) {
                    try {
                        handle(next)
                    } catch (error: Throwable) {
                        // Nothing the uploader does may throw into the app (principle 5).
                        val options = run?.options
                        if (options != null) report(options, error) else log("rrmobile uploader: ${error::class.simpleName}")
                    }
                }
            }
        }
        inbox.trySend(command)
    }

    // Everything below runs on the one thread.

    private fun handle(command: Command) {
        when (command) {
            is Command.Start -> {
                run = command.run
                stopped = false
                open(command.run, command.at)
            }

            is Command.Stop -> {
                if (!command.keepWaiting) waiting.clear()
                val run = run
                this.run = null
                if (run != null) {
                    val tag = if (command.reset) "close-permanent" else "close-temporary"
                    run.transport?.close(if (run.emitted) outgoing(custom(tag, emptyMap<String, Any>(), command.at), number()) else null)
                }
                if (command.reset) nextSequenceId = 0
                if (command.byApp) stopped = true
            }

            is Command.Emitted -> {
                emitted(command.run, command.event, command.isCheckout)
            }

            is Command.Custom -> {
                if (run?.ready ==
                    true
                ) {
                    recorder.addCustomEvent(command.tag, command.payload)
                } else {
                    keep(custom(command.tag, command.payload, command.at))
                }
            }

            is Command.Note -> {
                if (run?.ready == true) {
                    recorder.addAnnotation(command.annotation)
                } else {
                    Events.annotation(command.annotation)?.let { keep(Event(Events.ANNOTATION, it, command.at)) }
                }
            }
        }
    }

    /** Keeps a call made before the recording is ready. */
    private fun keep(event: Event) {
        if (stopped) return
        while (waiting.size >= MOST_WAITING) waiting.removeAt(0)
        waiting += event
    }

    /** One event of the recorder. They come one at a time, in order. */
    private fun emitted(
        run: Run,
        event: Event,
        isCheckout: Boolean,
    ) {
        if (this.run !== run) return
        val state = lifecycle(event)
        if (state == "background") run.backgroundedAt = event.timestamp
        if (state == "foreground") {
            val since = run.backgroundedAt
            run.backgroundedAt = null
            if (since != null && event.timestamp - since > run.options.sessionTimeout && !run.halted) {
                val fresh = newId()
                // Not when the app has reset the recording ID meanwhile: its `stop` is on its way here.
                if (recordingId.compareAndSet(run.recordingId, fresh)) {
                    // The old recording ended when the app left. A new one starts with this event.
                    run.transport
                        ?.close(if (run.emitted) outgoing(custom("close-permanent", emptyMap<String, Any>(), since), number()) else null)
                    run.recordingId = fresh
                    nextSequenceId = 0
                    open(run, event.timestamp)
                }
            }
            run.transport?.foreground()
        }
        val out = ArrayList<Triple<Event, Boolean, Long?>>()
        out += send(run, event, isCheckout)
        if (state == "background") run.transport?.background()
        if (event.type == EVENT_FULL_SNAPSHOT && !run.ready) {
            run.ready = true
            for (kept in waiting) out += send(run, kept, false)
            waiting.clear()
        }
        val emit = run.options.emit ?: return
        for ((sent, checkout, sequenceId) in out) {
            try {
                emit(sent, checkout, sequenceId)
            } catch (error: Throwable) {
                report(run.options, error)
            }
        }
    }

    private fun send(
        run: Run,
        event: Event,
        isCheckout: Boolean,
    ): Triple<Event, Boolean, Long?> {
        if (!run.emitted) {
            // Metadata is the first thing a backend sees of a recording, and nothing is sent before the recorder emits.
            run.emitted = true
            run.transport?.send(outgoing(custom("recording-meta", metadata(run), run.openedAt), null))
        }
        val sequenceId = if (isRecordingMeta(event)) null else number()
        run.transport?.send(outgoing(event, sequenceId))
        return Triple(event, isCheckout, sequenceId)
    }

    /** Gives [run] a transport for its recording ID. */
    private fun open(
        run: Run,
        timestamp: Long,
    ) {
        val options = run.options
        run.emitted = false
        run.openedAt = timestamp
        val addresses = Addresses.of(options.serverUrl, run.recordingId, options.publicApiKey)
        run.addresses = addresses
        // `start` has checked the address, so there is one.
        run.transport =
            if (addresses == null) {
                null
            } else {
                Transport(
                    scope,
                    network(options.allowedRedirects),
                    addresses,
                    options.publicApiKey,
                    options.maxQueueBytes,
                    timing,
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
            }
    }

    /** The recording's metadata, in the order of specs/api/uploader.md, "Recording metadata". */
    private fun metadata(run: Run): Map<String, Any?> {
        val options = run.options
        val payload = LinkedHashMap<String, Any?>()
        options.domain?.let { payload["domain"] = it }
        payload["includePii"] = options.record.includePii
        if (run.addresses?.idInAddress != true) payload["recordingId"] = run.recordingId
        val personal =
            if (options.record.includePii) {
                try {
                    run.platform.personal()
                } catch (error: Throwable) {
                    report(options, error)
                    emptyMap()
                }
            } else {
                emptyMap()
            }
        for (name in listOf("visitor", "timezone")) personal[name]?.let { payload[name] = it }
        run.platform.language()?.let { payload["language"] = it }
        for ((name, value) in personal) if (name !in payload) payload[name] = value
        payload.putAll(options.meta)
        // The last two are the uploader's to say, whatever the meta option holds, and keep their place.
        payload.remove("recordVersion")
        payload["recordVersion"] = RecordingSession.SDK_VERSION
        // A backend converts by it: what this uploader sends is the wireframe format.
        payload.remove("eventFormat")
        payload["eventFormat"] = EVENT_FORMAT
        return payload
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
            options.record.errorHandler?.invoke(error) ?: log("rrmobile uploader: ${error.message}")
        } catch (_: Throwable) {
            // An error handler that throws must not reach the app.
        }
    }

    companion object {
        /** What the events of a recording are that this uploader sends: the wireframe format, and not rrweb's own events. */
        internal const val EVENT_FORMAT: String = "wireframe"

        /** The most calls that are kept before the recording is ready. The oldest goes first. */
        const val MOST_WAITING = 1000
        private const val EVENT_FULL_SNAPSHOT = 2
        private const val EVENT_META = 4
        private const val EVENT_PLUGIN = 6

        private fun custom(
            tag: String,
            payload: Any?,
            timestamp: Long,
        ) = Event(Events.CUSTOM, Events.custom(tag, payload), timestamp)

        private fun isRecordingMeta(event: Event) = event.type == Events.CUSTOM && event.data["tag"] == "recording-meta"

        /** `background` or `foreground` for one of the recorder's lifecycle events. */
        private fun lifecycle(event: Event): String? {
            if (event.type != EVENT_PLUGIN || event.data["plugin"] != "rrmobile/lifecycle@1") return null
            return (event.data["payload"] as? Map<*, *>)?.get("state") as? String
        }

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

                Addresses.of(options.serverUrl, "id", options.publicApiKey) == null -> {
                    "serverUrl is not an http, https, ws or wss URL: ${options.serverUrl}"
                }

                else -> {
                    null
                }
            }
    }
}

@OptIn(ExperimentalTime::class)
private fun systemTime(): Long = Clock.System.now().toEpochMilliseconds()

/** A random UUID, in lowercase with hyphens. */
@OptIn(ExperimentalUuidApi::class)
private fun randomId(): String = Uuid.random().toString()

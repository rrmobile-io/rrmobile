package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.launch
import kotlin.time.Clock
import kotlin.time.ExperimentalTime

/**
 * A recording that this SDK makes itself, from the readings of its Compose reader: the desktop's.
 *
 * Everything but the reading runs on one background thread, in the order it was asked for:
 * comparing, making events and calling `emit` (specs/platforms/kmp.md, "Threads").
 */
@RRMobileInternalApi
public class RecordingSession(
    override val options: RecordOptions,
    private val emit: (Event, Boolean) -> Unit,
    private val platform: PlatformInfo,
    /** How long the recording waits for a root composable before it says that there is none. */
    private val rootWaitMs: Long = ROOT_WAIT_MS,
) : ReaderHost {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default.limitedParallelism(1))
    private val inbox = Channel<SessionMessage>(Channel.UNLIMITED)
    private val stopped = MutableStateFlow(false)

    // Everything below is touched only by the one coroutine that reads the inbox.
    private var last: Reading? = null
    private var started = false
    private var screenName: String? = null
    private var currentName = ""
    private var lastTimestamp = 0L
    private var sinceCheckout = 0
    private var lastCheckoutAt = 0L
    private var limitedReported = false
    private var limitedSaid = false
    private var rootMissingReported = false
    private var failures = 0
    private val waiting = ArrayList<SessionMessage>()
    private var inBackground = false
    private var checkoutNext = false
    private val pointers =
        SessionPointers(options.sampling, send = { data, timestamp -> send(EVENT_INCREMENTAL, data, timestamp) }) { wait ->
            scope.launch {
                delay(wait)
                inbox.trySend(SessionMessage.Moves(now()))
            }
        }

    /** The app's plugins. Made in [start]. */
    private var plugins: SessionPlugins? = null

    /** What sampling holds back of scrolls and input values, and the focus and blur of inputs. */
    private val sampler = Sampler(options.sampling)
    private var dueAsked = false

    public val isStopped: Boolean get() = stopped.value

    public fun start() {
        val running = SessionPlugins(options.plugins, ::report)
        plugins = running
        scope.launch {
            for (message in inbox) {
                if (stopped.value) break
                try {
                    handle(message)
                } catch (error: Throwable) {
                    report(error)
                }
            }
        }
        // A recording with no root composable on screen starts all the same, and says so once
        // (specs/platforms/kmp.md, "How a screen is read", rule 6).
        scope.launch {
            delay(rootWaitMs)
            inbox.trySend(SessionMessage.NoRoot(now()))
        }
        running.observe { name, payload -> inbox.trySend(SessionMessage.Plugin(name, payload, now())) }
    }

    public fun stop() {
        if (stopped.value) return
        stopped.value = true
        plugins?.stop()
        inbox.close()
        scope.cancel()
    }

    override fun onReading(reading: Reading) {
        inbox.trySend(SessionMessage.Read(reading, now()))
    }

    override fun onReaderError(error: Throwable) {
        inbox.trySend(SessionMessage.Failed(error, now()))
    }

    override fun onPointer(sample: PointerSample) {
        inbox.trySend(SessionMessage.Pointer(sample, now()))
    }

    public fun setScreenName(name: String) {
        inbox.trySend(SessionMessage.ScreenName(name, now()))
    }

    public fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        inbox.trySend(SessionMessage.Custom(tag, payload, now()))
    }

    public fun addAnnotation(annotation: Annotation) {
        inbox.trySend(SessionMessage.Note(annotation, now()))
    }

    public fun takeFullSnapshot(isCheckout: Boolean) {
        inbox.trySend(SessionMessage.Snapshot(isCheckout, now()))
    }

    /**
     * The app went to the background: a lifecycle event is emitted, and readings are not taken
     * until [foreground] (specs/api/recorder.md, "App lifecycle").
     */
    public fun background() {
        inbox.trySend(SessionMessage.Lifecycle(true, now()))
    }

    /** The app returned: a lifecycle event is emitted, and the next reading is a checkout. */
    public fun foreground() {
        inbox.trySend(SessionMessage.Lifecycle(false, now()))
    }

    private fun handle(message: SessionMessage) {
        when (message) {
            is SessionMessage.Read -> {
                if (!inBackground) read(message.reading, message.timestamp)
            }

            is SessionMessage.Pointer -> {
                val reading = last
                // The wireframe under a pointer is looked up in the last reading.
                if (reading != null && started && !inBackground) pointers.take(message.sample, reading, message.timestamp)
            }

            is SessionMessage.Moves -> {
                pointers.moves(message.timestamp)
            }

            is SessionMessage.Due -> {
                dueAsked = false
                if (started && !inBackground) held(message.timestamp)
            }

            is SessionMessage.Lifecycle -> {
                if (message.background == inBackground) return
                // A pointer that is down when the app leaves is taken away by the system.
                if (message.background && started) pointers.cancel(message.timestamp)
                inBackground = message.background
                if (!started) return
                send(EVENT_PLUGIN, lifecycleData(message.background), message.timestamp)
                // What changed in the background is recorded in the checkout that follows the return.
                if (!message.background) checkoutNext = true
            }

            is SessionMessage.NoRoot -> {
                if (!started) noRoot(message.timestamp)
            }

            is SessionMessage.Failed -> {
                failed(message.error)
            }

            is SessionMessage.ScreenName -> {
                if (message.name == screenName) return
                screenName = message.name
                // A name set before the first reading is the name the recording starts with.
                if (started) screenChanged(message.timestamp)
            }

            // The first two events of a recording are the meta event and the full snapshot
            // (specs/api/recorder.md): what the app adds before them waits for them.
            else -> {
                if (started) add(message) else waiting.add(message)
            }
        }
    }

    private fun add(message: SessionMessage) {
        when (message) {
            is SessionMessage.Custom -> send(EVENT_CUSTOM, Events.custom(message.tag, message.payload), message.timestamp)
            is SessionMessage.Note -> Events.annotation(message.annotation)?.let { send(EVENT_ANNOTATION, it, message.timestamp) }
            is SessionMessage.Plugin -> send(EVENT_PLUGIN, pluginData(message.name, message.payload), message.timestamp)
            is SessionMessage.Snapshot -> last?.let { snapshot(it, message.timestamp, message.isCheckout) }
            else -> Unit
        }
    }

    private fun read(
        reading: Reading,
        timestamp: Long,
    ) {
        failures = 0
        val before = last
        last = reading
        if (reading.limited && !limitedReported) {
            limitedReported = true
            report(IllegalStateException("rrmobile cannot read this Compose release in full: the recording has no text."))
        }
        if (!started || before == null) {
            begin(reading, timestamp)
            return
        }
        if (checkoutNext) {
            checkoutNext = false
            snapshot(reading, timestamp, isCheckout = true)
            sayLimited(reading, timestamp)
            return
        }
        val name = screenName ?: reading.defaultScreenName
        if (before.root.width != reading.root.width || before.root.height != reading.root.height) {
            send(EVENT_INCREMENTAL, resizeData(reading), timestamp)
            snapshot(reading, timestamp, isCheckout = true)
            return
        }
        if (name != currentName) {
            snapshot(reading, timestamp, isCheckout = true)
            return
        }
        Differ.holdIgnored(before.root, reading.root)
        val changes = Differ.diff(before.root, reading.root)
        if (changes.hasUiChange) {
            send(EVENT_INCREMENTAL, mutationData(changes), timestamp)
        }
        // Scrolls, input values, focus and blur, as `sampling` has them.
        for (data in sampler.take(changes, timestamp)) send(EVENT_INCREMENTAL, data, timestamp)
        held(timestamp)
        sayLimited(reading, timestamp)
        checkoutIfDue(reading, timestamp)
    }

    /** Emits what sampling held back and is due now, and asks to be called again for what still waits. */
    private fun held(timestamp: Long) {
        val next = sampler.nextDue ?: return
        if (next <= timestamp) {
            val reading = last ?: return
            val ids = idsOf(reading.root)
            for (data in sampler.due(timestamp, ids::contains)) send(EVENT_INCREMENTAL, data, timestamp)
        }
        val wait = (sampler.nextDue ?: return) - timestamp
        if (dueAsked) return
        dueAsked = true
        scope.launch {
            delay(wait.coerceAtLeast(1))
            inbox.trySend(SessionMessage.Due(now()))
        }
    }

    /** A recording that has no text says so of itself, once (feature spec 013, rule 7). */
    private fun sayLimited(
        reading: Reading,
        timestamp: Long,
    ) {
        if (!reading.limited || limitedSaid) return
        limitedSaid = true
        send(EVENT_CUSTOM, limitedData(reading), timestamp)
    }

    private fun begin(
        reading: Reading,
        timestamp: Long,
    ) {
        snapshot(reading, timestamp, isCheckout = started)
        started = true
        sayLimited(reading, timestamp)
        flushWaiting()
    }

    /** No root composable was on screen: the recording starts with an empty screen. */
    private fun noRoot(timestamp: Long) {
        if (!rootMissingReported) {
            rootMissingReported = true
            report(IllegalStateException("rrmobile found no RRMobileRoot around the app's content: the recording holds no screen."))
        }
        val empty = Reading(Wireframe(ROOT_ID, "root"), density = 1.0, rightToLeft = false, defaultScreenName = "")
        snapshot(empty, timestamp, isCheckout = false)
        started = true
        flushWaiting()
    }

    private fun flushWaiting() {
        val messages = ArrayList(waiting)
        waiting.clear()
        for (message in messages) add(message)
    }

    private fun screenChanged(timestamp: Long) {
        last?.let { snapshot(it, timestamp, isCheckout = true) }
    }

    /** Five failed readings in a row stop the recording (specs/platforms/kmp.md, "How the UI is observed"). */
    private fun failed(error: Throwable) {
        report(error)
        failures += 1
        if (failures >= MAX_FAILURES) {
            report(IllegalStateException("rrmobile stopped the recording after $MAX_FAILURES failed readings in a row."))
            stop()
        }
    }

    private fun checkoutIfDue(
        reading: Reading,
        timestamp: Long,
    ) {
        val nth = options.checkoutEveryNth
        val ms = options.checkoutEveryNms
        val due = (nth != null && nth > 0 && sinceCheckout >= nth) || (ms != null && ms > 0 && timestamp - lastCheckoutAt >= ms)
        if (due) snapshot(reading, timestamp, isCheckout = true)
    }

    /** A meta event and then a full snapshot. */
    private fun snapshot(
        reading: Reading,
        timestamp: Long,
        isCheckout: Boolean,
    ) {
        currentName = screenName ?: reading.defaultScreenName
        send(EVENT_META, metaData(reading, currentName, options, platform), timestamp, isCheckout, counts = false)
        send(
            EVENT_FULL_SNAPSHOT,
            linkedMapOf("node" to reading.root.toMap(isRoot = true), "initialOffset" to linkedMapOf("top" to 0, "left" to 0)),
            timestamp,
            isCheckout,
            counts = false,
        )
        sinceCheckout = 0
        lastCheckoutAt = timestamp
        // The snapshot holds every value as it is now, so nothing older is still owed.
        sampler.reset()
    }

    private fun send(
        type: Int,
        data: Map<String, Any?>,
        timestamp: Long,
        isCheckout: Boolean = false,
        counts: Boolean = true,
    ) {
        // An event's timestamp is never lower than the one before it (specs/format/events.md).
        val at = if (timestamp < lastTimestamp) lastTimestamp else timestamp
        lastTimestamp = at
        val made = Event(type, data, at)
        val event = plugins?.process(made) ?: made
        if (counts && type == EVENT_INCREMENTAL) sinceCheckout += 1
        try {
            emit(event, isCheckout)
        } catch (error: Throwable) {
            report(error)
        }
    }

    /** Nothing the SDK does may throw into the app (principle 5). */
    private fun report(error: Throwable) {
        try {
            options.errorHandler?.invoke(error)
        } catch (_: Throwable) {
        }
    }

    @OptIn(ExperimentalTime::class)
    private fun now(): Long = Clock.System.now().toEpochMilliseconds()

    @RRMobileInternalApi
    public companion object {
        /** `VERSION_NAME` in gradle.properties, which the build writes into a constant. */
        public const val SDK_VERSION: String = VERSION_NAME
        public const val ROOT_ID: Int = 1
        private const val ROOT_WAIT_MS = 2_000L
        private const val MAX_FAILURES = 5
    }
}

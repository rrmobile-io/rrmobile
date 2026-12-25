package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.RecordPlugin
import io.rrmobile.kmp.TouchInteraction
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

/** What the meta event says of where the recording was made (specs/platforms/kmp.md, "Meta event"). */
@RRMobileInternalApi
public class PlatformInfo(
    public val os: String,
    public val osVersion: String,
    public val locale: String?,
    public val appVersion: String,
    public val appBuild: String,
)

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
    private sealed class Message(
        val timestamp: Long,
    ) {
        class Read(
            val reading: Reading,
            timestamp: Long,
        ) : Message(timestamp)

        class ScreenName(
            val name: String,
            timestamp: Long,
        ) : Message(timestamp)

        class Custom(
            val tag: String,
            val payload: Any?,
            timestamp: Long,
        ) : Message(timestamp)

        class Note(
            val annotation: Annotation,
            timestamp: Long,
        ) : Message(timestamp)

        class Plugin(
            val name: String,
            val payload: Any?,
            timestamp: Long,
        ) : Message(timestamp)

        class Snapshot(
            val isCheckout: Boolean,
            timestamp: Long,
        ) : Message(timestamp)

        class Lifecycle(
            val background: Boolean,
            timestamp: Long,
        ) : Message(timestamp)

        class Pointer(
            val sample: PointerSample,
            timestamp: Long,
        ) : Message(timestamp)

        class Moves(
            timestamp: Long,
        ) : Message(timestamp)

        class Due(
            timestamp: Long,
        ) : Message(timestamp)

        class NoRoot(
            timestamp: Long,
        ) : Message(timestamp)

        class Failed(
            val error: Throwable,
            timestamp: Long,
        ) : Message(timestamp)
    }

    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default.limitedParallelism(1))
    private val inbox = Channel<Message>(Channel.UNLIMITED)
    private val stopped = MutableStateFlow(false)
    private val pluginStops = ArrayList<() -> Unit>()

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
    private val waiting = ArrayList<Message>()
    private var inBackground = false
    private var checkoutNext = false

    /** A pointer that is down. */
    private class Held(
        val pointerId: Int,
        val device: Int,
        var x: Double,
        var y: Double,
        var id: Int,
    )

    /** One recorded place of a pointer. */
    private class Position(
        val x: Double,
        val y: Double,
        val id: Int,
        val at: Long,
        val pointerId: Int,
        val mouse: Boolean,
    )

    private val held = LinkedHashMap<Long, Held>()

    /** The positions that wait to be emitted together, oldest first. */
    private val trail = ArrayList<Position>()

    /** When each pointer's last position was taken, and its newest place since. */
    private val takenAt = HashMap<Long, Long>()
    private val newest = HashMap<Long, Position>()
    private var movesDue = false

    /** The app's plugins, without the ones that took a name of the recorder's own. Made in [start]. */
    private var plugins: List<RecordPlugin> = emptyList()

    /** What sampling holds back of scrolls and input values, and the focus and blur of inputs. */
    private val sampler = Sampler(options.sampling)
    private var dueAsked = false

    public val isStopped: Boolean get() = stopped.value

    public fun start() {
        plugins = Plugins.allowed(options.plugins, ::report)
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
            inbox.trySend(Message.NoRoot(now()))
        }
        for (plugin in plugins) {
            val observer = plugin.observer ?: continue
            try {
                pluginStops.add(observer({ payload -> inbox.trySend(Message.Plugin(plugin.name, payload, now())) }, null, plugin.options))
            } catch (error: Throwable) {
                report(error)
            }
        }
    }

    public fun stop() {
        if (stopped.value) return
        stopped.value = true
        for (stop in pluginStops) {
            try {
                stop()
            } catch (error: Throwable) {
                report(error)
            }
        }
        inbox.close()
        scope.cancel()
    }

    override fun onReading(reading: Reading) {
        inbox.trySend(Message.Read(reading, now()))
    }

    override fun onReaderError(error: Throwable) {
        inbox.trySend(Message.Failed(error, now()))
    }

    override fun onPointer(sample: PointerSample) {
        inbox.trySend(Message.Pointer(sample, now()))
    }

    public fun setScreenName(name: String) {
        inbox.trySend(Message.ScreenName(name, now()))
    }

    public fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        inbox.trySend(Message.Custom(tag, payload, now()))
    }

    public fun addAnnotation(annotation: Annotation) {
        inbox.trySend(Message.Note(annotation, now()))
    }

    public fun takeFullSnapshot(isCheckout: Boolean) {
        inbox.trySend(Message.Snapshot(isCheckout, now()))
    }

    /**
     * The app went to the background: a lifecycle event is emitted, and readings are not taken
     * until [foreground] (specs/api/recorder.md, "App lifecycle").
     */
    public fun background() {
        inbox.trySend(Message.Lifecycle(true, now()))
    }

    /** The app returned: a lifecycle event is emitted, and the next reading is a checkout. */
    public fun foreground() {
        inbox.trySend(Message.Lifecycle(false, now()))
    }

    private fun handle(message: Message) {
        when (message) {
            is Message.Read -> {
                if (!inBackground) read(message.reading, message.timestamp)
            }

            is Message.Pointer -> {
                pointer(message.sample, message.timestamp)
            }

            is Message.Moves -> {
                movesDue = false
                flushMoves(message.timestamp)
            }

            is Message.Due -> {
                dueAsked = false
                if (started && !inBackground) held(message.timestamp)
            }

            is Message.Lifecycle -> {
                if (message.background == inBackground) return
                // A pointer that is down when the app leaves is taken away by the system.
                if (message.background) cancelPointers(message.timestamp)
                inBackground = message.background
                if (!started) return
                send(
                    EVENT_PLUGIN,
                    linkedMapOf(
                        "plugin" to LIFECYCLE_PLUGIN,
                        "payload" to linkedMapOf("state" to if (message.background) "background" else "foreground"),
                    ),
                    message.timestamp,
                )
                // What changed in the background is recorded in the checkout that follows the return.
                if (!message.background) checkoutNext = true
            }

            is Message.NoRoot -> {
                if (!started) noRoot(message.timestamp)
            }

            is Message.Failed -> {
                failed(message.error)
            }

            is Message.ScreenName -> {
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

    private fun add(message: Message) {
        when (message) {
            is Message.Custom -> send(EVENT_CUSTOM, Events.custom(message.tag, message.payload), message.timestamp)
            is Message.Note -> Events.annotation(message.annotation)?.let { send(EVENT_ANNOTATION, it, message.timestamp) }
            is Message.Plugin -> send(EVENT_PLUGIN, linkedMapOf("plugin" to message.name, "payload" to message.payload), message.timestamp)
            is Message.Snapshot -> last?.let { snapshot(it, message.timestamp, message.isCheckout) }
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
            send(
                EVENT_INCREMENTAL,
                linkedMapOf(
                    "source" to SOURCE_VIEWPORT_RESIZE,
                    "width" to Wireframe.point(reading.root.width),
                    "height" to Wireframe.point(reading.root.height),
                ),
                timestamp,
            )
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
            send(
                EVENT_INCREMENTAL,
                linkedMapOf(
                    "source" to SOURCE_MUTATION,
                    "removes" to changes.removes,
                    "adds" to changes.adds,
                    "texts" to changes.texts,
                    "attributes" to changes.attributes,
                ),
                timestamp,
            )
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
            val ids = HashSet<Int>()

            fun collect(node: Wireframe) {
                ids.add(node.id)
                for (child in node.children) collect(child)
            }
            collect(reading.root)
            for (data in sampler.due(timestamp, ids::contains)) send(EVENT_INCREMENTAL, data, timestamp)
        }
        val wait = (sampler.nextDue ?: return) - timestamp
        if (dueAsked) return
        dueAsked = true
        scope.launch {
            delay(wait.coerceAtLeast(1))
            inbox.trySend(Message.Due(now()))
        }
    }

    // -------------------------------------------------------------- pointers ---

    /** A press, a release or a move of a pointer (feature spec 013, "Pointers on the desktop"). */
    private fun pointer(
        sample: PointerSample,
        timestamp: Long,
    ) {
        val reading = last ?: return
        if (!started || inBackground) return
        // The wireframe under a pointer is looked up in the last reading.
        val hit = HitTest.at(reading.root, sample.x, sample.y)
        val x = sample.x
        val y = sample.y
        when (sample.action) {
            PointerAction.Press -> {
                if (sample.key in held) return
                // A press outside everything that is recorded is not the recording's.
                val target = hit ?: return
                // The lowest number that no pointer on the screen has.
                var pointerId = 0
                while (held.values.any { it.pointerId == pointerId }) pointerId++
                held[sample.key] = Held(pointerId, sample.device, x, y, target)
                interaction(TouchInteraction.TouchStart, target, x, y, sample.device, pointerId, timestamp)
            }

            PointerAction.Release, PointerAction.Cancel -> {
                val was = held.remove(sample.key) ?: return
                val kind = if (sample.action == PointerAction.Release) TouchInteraction.TouchEnd else TouchInteraction.TouchCancel
                interaction(kind, hit ?: ROOT_ID, x, y, was.device, was.pointerId, timestamp)
                // The system gives a finger a new key each time it comes down.
                takenAt.remove(sample.key)
            }

            PointerAction.Move -> {
                val interval = options.sampling.touchMove ?: return
                val was = held[sample.key]
                val mouse = sample.device == PointerSample.MOUSE
                // A mouse is followed with no button down too, while it is over what is recorded.
                if (was == null && (!mouse || hit == null)) return
                val position = Position(x, y, hit ?: ROOT_ID, timestamp, was?.pointerId ?: 0, mouse)
                if (was != null) {
                    was.x = x
                    was.y = y
                    was.id = position.id
                }
                val taken = takenAt[sample.key]
                if (taken == null || timestamp - taken >= interval) {
                    takenAt[sample.key] = timestamp
                    newest.remove(sample.key)
                    trail.add(position)
                } else {
                    // Kept, so that where the pointer came to rest is recorded as well.
                    newest[sample.key] = position
                }
                if (!movesDue) {
                    movesDue = true
                    scope.launch {
                        delay(options.sampling.touchMoveCallback.coerceAtLeast(0))
                        inbox.trySend(Message.Moves(now()))
                    }
                }
            }
        }
    }

    private fun interaction(
        kind: TouchInteraction,
        id: Int,
        x: Double,
        y: Double,
        device: Int,
        pointerId: Int,
        timestamp: Long,
    ) {
        // The way to a press or a release comes before it.
        flushMoves(timestamp)
        val sampling = options.sampling
        if (!sampling.touchInteraction || sampling.touchInteractions[kind] == false) return
        send(
            EVENT_INCREMENTAL,
            linkedMapOf(
                "source" to SOURCE_TOUCH_INTERACTION,
                "type" to kind.number,
                "id" to id,
                "x" to Wireframe.point(x),
                "y" to Wireframe.point(y),
                "pointerType" to device,
                "pointerId" to pointerId,
            ),
            timestamp,
        )
    }

    /**
     * Emits the positions collected so far: a mouse's as a mouse move, with a button down or
     * not, as rrweb records them, and a finger's and a pen's as a touch move (specs/format/events.md).
     */
    private fun flushMoves(timestamp: Long) {
        for ((key, position) in newest) {
            takenAt[key] = position.at
            trail.add(position)
        }
        newest.clear()
        if (trail.isEmpty()) return
        trail.sortBy { it.at }
        for (mouse in listOf(true, false)) {
            val positions =
                trail.filter { it.mouse == mouse }.map { position ->
                    val map =
                        linkedMapOf<String, Any?>(
                            "x" to Wireframe.point(position.x),
                            "y" to Wireframe.point(position.y),
                            "id" to position.id,
                            "timeOffset" to minOf(position.at - timestamp, 0L),
                        )
                    if (!mouse && position.pointerId != 0) map["pointerId"] = position.pointerId
                    map
                }
            if (positions.isEmpty()) continue
            send(
                EVENT_INCREMENTAL,
                linkedMapOf("source" to if (mouse) SOURCE_MOUSE_MOVE else SOURCE_TOUCH_MOVE, "positions" to positions),
                timestamp,
            )
        }
        trail.clear()
    }

    private fun cancelPointers(timestamp: Long) {
        if (!started) {
            held.clear()
            return
        }
        for (was in held.values.toList()) {
            interaction(
                TouchInteraction.TouchCancel,
                was.id,
                was.x,
                was.y,
                was.device,
                was.pointerId,
                timestamp,
            )
        }
        held.clear()
        flushMoves(timestamp)
        takenAt.clear()
    }

    /** A recording that has no text says so of itself, once (feature spec 013, rule 7). */
    private fun sayLimited(
        reading: Reading,
        timestamp: Long,
    ) {
        if (!reading.limited || limitedSaid) return
        limitedSaid = true
        send(
            EVENT_CUSTOM,
            linkedMapOf("tag" to "rrmobile-reader-limited", "payload" to linkedMapOf("builtWith" to reading.builtWith)),
            timestamp,
        )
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
        val rrmobile = LinkedHashMap<String, Any?>()
        rrmobile["version"] = FORMAT_VERSION
        rrmobile["platform"] = "kmp"
        rrmobile["toolkit"] = "compose"
        rrmobile["sdk"] = SDK_VERSION
        rrmobile["appVersion"] = options.appVersion ?: platform.appVersion
        rrmobile["appBuild"] = options.appBuild ?: platform.appBuild
        rrmobile["osVersion"] = platform.osVersion
        rrmobile["density"] = reading.density
        rrmobile["layoutDirection"] = if (reading.rightToLeft) "rtl" else "ltr"
        rrmobile["os"] = platform.os
        platform.locale?.let { rrmobile["locale"] = it }
        val meta =
            linkedMapOf<String, Any?>(
                "href" to currentName,
                "width" to Wireframe.point(reading.root.width),
                "height" to Wireframe.point(reading.root.height),
                "rrmobile" to rrmobile,
            )
        send(EVENT_META, meta, timestamp, isCheckout, counts = false)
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
        var event = Event(type, data, at)
        for (plugin in plugins) {
            val processor = plugin.eventProcessor ?: continue
            try {
                event = processor(event)
            } catch (error: Throwable) {
                report(error)
            }
        }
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
        private const val FORMAT_VERSION = 1
        private const val ROOT_WAIT_MS = 2_000L
        private const val MAX_FAILURES = 5
        private const val EVENT_FULL_SNAPSHOT = 2
        private const val EVENT_INCREMENTAL = 3
        private const val EVENT_META = 4
        private const val EVENT_CUSTOM = 5
        private const val EVENT_PLUGIN = 6
        private const val EVENT_ANNOTATION = 8
        private const val SOURCE_MUTATION = 0
        private const val SOURCE_MOUSE_MOVE = 1
        private const val SOURCE_TOUCH_INTERACTION = 2
        private const val SOURCE_TOUCH_MOVE = 6
        private const val SOURCE_SCROLL = 3
        private const val SOURCE_VIEWPORT_RESIZE = 4
        private const val SOURCE_INPUT = 5
        private const val LIFECYCLE_PLUGIN = "rrmobile/lifecycle@1"
    }
}

/** The data of the events an app adds, for the uploader, which adds some of them itself. */
@RRMobileInternalApi
public object Events {
    public const val CUSTOM: Int = 5
    public const val ANNOTATION: Int = 8

    public fun custom(
        tag: String,
        payload: Any?,
    ): Map<String, Any?> = linkedMapOf("tag" to tag, "payload" to payload)

    /** Null for a timeline marker with no text, which is ignored (specs/api/recorder.md). */
    public fun annotation(annotation: Annotation): Map<String, Any?>? {
        val data = LinkedHashMap<String, Any?>()
        when (annotation) {
            is Annotation.Caption -> {
                data["type"] = "caption"
                annotation.text?.let { data["text"] = it }
            }

            is Annotation.TimelineMarker -> {
                if (annotation.text.isEmpty()) return null
                data["type"] = "timelineMarker"
                data["text"] = annotation.text
            }
        }
        return data
    }
}

/** The recording the common calls reach, on a target where this SDK makes the recording itself. */
@RRMobileInternalApi
public object ActiveRecording {
    private val state = MutableStateFlow<RecordingSession?>(null)

    public val current: RecordingSession? get() = state.value

    /** Makes [session] the active recording. False when another one is active. */
    public fun begin(session: RecordingSession): Boolean = state.compareAndSet(null, session)

    public fun end(session: RecordingSession) {
        state.compareAndSet(session, null)
    }
}

package io.rrmobile.android.internal

import io.rrmobile.android.Event
import io.rrmobile.android.InputSampling
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.RecordPlugin
import io.rrmobile.android.TouchInteraction

/**
 * Turns what the main thread read into events, in order, on the recorder's background thread.
 * Everything here runs on that one thread. It keeps the last tree that was emitted, so a UI
 * change is the difference from it and a checkout can be written without reading the UI again.
 */
internal class Pipeline(
    private val options: RecordOptions,
    private val plugins: List<RecordPlugin>,
    private val emit: (Event, Boolean) -> Unit,
    private val report: (Throwable) -> Unit,
) {
    private val masker = Masker(options, report)
    private val sampling = options.sampling

    private var tree: Node? = null
    private var ids: Set<Int> = emptySet()
    private var meta: Map<String, Any?> = emptyMap()

    /** Custom, annotation and plugin events that arrived before the first full snapshot. */
    private val held = ArrayList<Event>()

    private var incrementalSinceSnapshot = 0
    private var lastSnapshotAt = 0L
    private var checkoutDue = false

    private val lastScrollAt = HashMap<Int, Long>()
    private val waitingScrolls = LinkedHashMap<Int, ScrollChange>()

    private class WaitingInput(val change: InputChange, val since: Long)

    /** With `sampling.input` set to last: the latest value of each input still being edited. */
    private val waitingInputs = LinkedHashMap<Int, WaitingInput>()

    /** Emits a meta event and a full snapshot of [root]. */
    fun snapshot(root: Wireframe, meta: Map<String, Any?>, timestamp: Long, isCheckout: Boolean) {
        val first = tree == null
        val node = masker.node(root)
        tree = node
        ids = collect(node, HashSet())
        this.meta = meta
        // The snapshot holds every value as it is now, so nothing older is still owed.
        waitingScrolls.clear()
        waitingInputs.clear()
        writeSnapshot(timestamp, isCheckout)
        if (first) {
            // The first two events are always the meta event and the snapshot. What the app
            // added before them follows now, no earlier than they are.
            for (event in held) send(Event(event.type, event.data, maxOf(event.timestamp, timestamp)), false)
            held.clear()
        }
    }

    /**
     * Emits what changed since the last reading. [toolkit] is which toolkits this reading
     * recorded: a checkout written from this tree says so in its meta event.
     */
    fun update(root: Wireframe, timestamp: Long, toolkit: String) {
        val old = tree ?: return
        // An ignored input stays as it was recorded until the next full snapshot.
        val node = Ignored.freeze(old, masker.node(root))
        val changes = Differ.diff(old, node)
        tree = node
        ids = changes.ids
        retool(toolkit)

        if (changes.hasMutation) incremental(changes.mutation(), timestamp)
        for (scroll in changes.scrolls) {
            val last = lastScrollAt[scroll.id]
            if (last == null || timestamp - last >= sampling.scroll) scroll(scroll, timestamp) else waitingScrolls[scroll.id] = scroll
        }
        for (input in changes.inputs) {
            if (sampling.input == InputSampling.All || (!input.isText && !input.isSlider)) {
                input(input, timestamp)
            } else {
                waitingInputs[input.id] = WaitingInput(input, timestamp)
            }
        }
        for (id in changes.blurred) {
            // Editing ended: the last value of the input goes out before the blur.
            waitingInputs.remove(id)?.let { if (id in ids) input(it.change, timestamp) }
            if (id in ids && allowed(TouchInteraction.Blur)) {
                incremental(linkedMapOf("source" to SOURCE_INTERACTION, "type" to TouchInteraction.Blur.number, "id" to id), timestamp)
            }
        }
        for (id in changes.focused) {
            if (allowed(TouchInteraction.Focus)) {
                incremental(linkedMapOf("source" to SOURCE_INTERACTION, "type" to TouchInteraction.Focus.number, "id" to id), timestamp)
            }
        }
        waiting(timestamp)
        finish(timestamp)
    }

    /** Keeps the meta event that goes with the tree in step with the toolkits its reading recorded. */
    private fun retool(toolkit: String) {
        val about = meta["rrmobile"] as? Map<*, *> ?: return
        if (about["toolkit"] == toolkit) return
        val changed = LinkedHashMap<String, Any?>(meta)
        changed["rrmobile"] = LinkedHashMap<Any?, Any?>(about).also { it["toolkit"] = toolkit }
        meta = changed
    }

    /** Called on every tick, also when nothing changed: emits what sampling held back. */
    fun tick(timestamp: Long) {
        if (tree == null) return
        waiting(timestamp)
        finish(timestamp)
    }

    /** A touch interaction, a touch move or a viewport resize, read on the main thread. */
    fun interaction(data: Map<String, Any?>, timestamp: Long) {
        if (tree == null) return
        incremental(data, timestamp)
        finish(timestamp)
    }

    /** A custom, annotation or plugin event. These do not count towards a checkout. */
    fun extra(type: Int, data: Map<String, Any?>, timestamp: Long) {
        val event = Event(type, data, timestamp)
        if (tree == null) held.add(event) else send(event, false)
    }

    private fun waiting(timestamp: Long) {
        if (waitingScrolls.isNotEmpty()) {
            val entries = waitingScrolls.entries.iterator()
            while (entries.hasNext()) {
                val (id, scroll) = entries.next()
                if (id !in ids) {
                    entries.remove()
                } else if (timestamp - (lastScrollAt[id] ?: 0L) >= sampling.scroll) {
                    entries.remove()
                    scroll(scroll, timestamp)
                }
            }
        }
        if (waitingInputs.isNotEmpty()) {
            val entries = waitingInputs.entries.iterator()
            while (entries.hasNext()) {
                val (id, waiting) = entries.next()
                if (id !in ids) {
                    entries.remove()
                } else if (waiting.change.isSlider && timestamp - waiting.since >= SLIDER_SETTLE_MS) {
                    // A slider has no focus to lose. It is done when it has stopped moving.
                    entries.remove()
                    input(waiting.change, timestamp)
                }
            }
        }
    }

    private fun scroll(scroll: ScrollChange, timestamp: Long) {
        lastScrollAt[scroll.id] = timestamp
        incremental(linkedMapOf("source" to SOURCE_SCROLL, "id" to scroll.id, "x" to scroll.x, "y" to scroll.y), timestamp)
    }

    private fun input(input: InputChange, timestamp: Long) {
        incremental(linkedMapOf("source" to SOURCE_INPUT, "id" to input.id, "text" to input.text, "isChecked" to input.isChecked), timestamp)
    }

    private fun allowed(interaction: TouchInteraction): Boolean =
        sampling.touchInteraction && sampling.touchInteractions[interaction] != false

    private fun incremental(data: Map<String, Any?>, timestamp: Long) {
        send(Event(EVENT_INCREMENTAL, data, timestamp), false)
        incrementalSinceSnapshot++
        val nth = options.checkoutEveryNth
        val nms = options.checkoutEveryNms
        if ((nth != null && incrementalSinceSnapshot >= nth) || (nms != null && timestamp - lastSnapshotAt > nms)) checkoutDue = true
    }

    /**
     * A checkout is written after all the events of one reading, never between them: the tree
     * kept here already holds everything those events say.
     */
    private fun finish(timestamp: Long) {
        if (checkoutDue) writeSnapshot(timestamp, true)
    }

    private fun writeSnapshot(timestamp: Long, isCheckout: Boolean) {
        val node = tree ?: return
        incrementalSinceSnapshot = 0
        lastSnapshotAt = timestamp
        checkoutDue = false
        send(Event(EVENT_META, meta, timestamp), isCheckout)
        send(
            Event(
                EVENT_FULL_SNAPSHOT,
                linkedMapOf("node" to node.toMap(), "initialOffset" to linkedMapOf("top" to 0, "left" to 0)),
                timestamp,
            ),
            isCheckout,
        )
    }

    /** Every event passes each plugin's event processor, then goes to emit. */
    private fun send(event: Event, isCheckout: Boolean) {
        var processed = event
        for (plugin in plugins) {
            val processor = plugin.eventProcessor ?: continue
            try {
                processed = processor(processed)
            } catch (error: Throwable) {
                // A failed event processor is skipped for this event.
                report(error)
            }
        }
        emit(processed, isCheckout)
    }

    private fun collect(node: Node, into: HashSet<Int>): HashSet<Int> {
        into.add(node.id)
        for (child in node.children) collect(child, into)
        return into
    }

    companion object {
        const val EVENT_FULL_SNAPSHOT = 2
        const val EVENT_INCREMENTAL = 3
        const val EVENT_META = 4
        const val EVENT_CUSTOM = 5
        const val EVENT_PLUGIN = 6
        const val EVENT_ANNOTATION = 8
        const val SOURCE_INTERACTION = 2
        const val SOURCE_SCROLL = 3
        const val SOURCE_RESIZE = 4
        const val SOURCE_INPUT = 5
        const val SOURCE_TOUCH_MOVE = 6
        private const val SLIDER_SETTLE_MS = 300L
    }
}

package io.rrmobile.android.internal.events

import io.rrmobile.android.Event
import io.rrmobile.android.RecordOptions
import io.rrmobile.android.RecordPlugin
import io.rrmobile.android.internal.Masker
import io.rrmobile.android.internal.Node
import io.rrmobile.android.internal.Wireframe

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
    private val held = HeldBack(options.sampling, ::known, ::incremental)
    private val guests = GuestMounts(::incremental, held::changed)

    /** Called when the copy of a guest's subtree is of no use and the guest has to hand it over again. */
    var onTreeWanted: ((guest: Any) -> Unit)? = null

    init {
        masker.guestTree = { guest -> guests.copyOf(guest) }
    }

    private var tree: Node? = null
    private var ids: Set<Int> = emptySet()
    private var meta: Map<String, Any?> = emptyMap()

    /** Custom, annotation and plugin events that arrived before the first full snapshot. */
    private val early = ArrayList<Event>()

    private var incrementalSinceSnapshot = 0
    private var lastSnapshotAt = 0L
    private var checkoutDue = false

    /**
     * Emits a meta event and a full snapshot of [root]. [guestsOnly] says that the reading
     * recorded nothing a native view shows but the views of guests: the meta event's `toolkit`
     * is then the guests' alone (feature spec 012, rule 49).
     */
    fun snapshot(
        root: Wireframe,
        meta: Map<String, Any?>,
        timestamp: Long,
        isCheckout: Boolean,
        guestsOnly: Boolean = false,
    ) {
        val first = tree == null
        val node = masker.node(root)
        tree = node
        ids = collectIds(node, HashSet())
        this.meta = meta
        guests.hostToolkit = (meta["rrmobile"] as? Map<*, *>)?.get("toolkit") as? String ?: ""
        guests.guestsOnly = guestsOnly
        guests.mount(node)
        for (copy in guests.mounts.keys) guests.natives(copy, timestamp, false)
        retool()
        // The snapshot holds every value as it is now, so nothing older is still owed.
        held.clear()
        writeSnapshot(timestamp, isCheckout)
        if (first) {
            // The first two events are always the meta event and the snapshot. What the app
            // added before them follows now, no earlier than they are.
            for (event in early) send(Event(event.type, event.data, maxOf(event.timestamp, timestamp)), false)
            early.clear()
        }
    }

    /**
     * Emits what changed since the last reading. [toolkit] is which toolkits this reading
     * recorded: a checkout written from this tree says so in its meta event.
     */
    fun update(
        root: Wireframe,
        timestamp: Long,
        toolkit: String,
        guestsOnly: Boolean = false,
    ) {
        val old = tree ?: return
        // An ignored input stays as it was recorded until the next full snapshot.
        val node = Ignored.freeze(old, masker.node(root))
        val changes = Differ.diff(old, node)
        tree = node
        ids = changes.ids
        guests.hostToolkit = toolkit
        guests.guestsOnly = guestsOnly
        guests.mount(node)
        retool()

        if (changes.hasMutation) incremental(changes.mutation(), timestamp)
        held.changed(changes, timestamp)
        for (copy in guests.mounts.keys) guests.natives(copy, timestamp, true)
        held.tick(timestamp)
        finish(timestamp)
    }

    private fun known(id: Int): Boolean = id in ids || id in guests.nativeIds

    /**
     * A guest's whole subtree (feature spec 012, rule 19): [node] is a wireframe with everything
     * inside it, or null when the guest shows nothing. It replaces what the guest showed before.
     */
    fun guestTree(
        guest: Any,
        node: Map<String, Any?>?,
        toolkit: String,
        timestamp: Long,
    ) {
        val copy = guests.copyOf(guest)
        val before = copy.rootId
        copy.replace(node)
        copy.toolkit = toolkit
        // The native views inside the old subtree went with it. They are in the new one from the start.
        copy.placed.clear()
        val host = guests.mounts[copy]
        if (tree == null || host == null) return
        guests.natives(copy, timestamp, false)
        retool()
        val inside = copy.toMap()
        if (before == null && inside == null) return
        incremental(
            linkedMapOf(
                "source" to SOURCE_MUTATION,
                "removes" to if (before == null) emptyList() else listOf(linkedMapOf("parentId" to host, "id" to before)),
                "adds" to if (inside == null) emptyList() else listOf(linkedMapOf("parentId" to host, "nextId" to null, "node" to inside)),
                "texts" to emptyList<Any?>(),
                "attributes" to emptyList<Any?>(),
            ),
            timestamp,
        )
        finish(timestamp)
    }

    /**
     * The `data` of one incremental event that a guest hands over (rules 15 and 16). It is
     * emitted as it is, and the copy of the guest's subtree follows it. Dropped while the guest
     * has handed over no subtree, and while its view is not in the recording.
     */
    fun guestChange(
        guest: Any,
        data: Map<String, Any?>,
        timestamp: Long,
    ) {
        val copy = guests.knownCopyOf(guest) ?: return
        if (copy.isEmpty) return
        val before = copy.rootId
        copy.apply(data)
        val host = guests.mounts[copy]
        if (copy.broken) {
            // The change names a wireframe the copy does not have. What was emitted for the
            // guest is taken out, and the guest hands over its whole subtree again.
            if (tree != null && host != null && before != null) {
                incremental(
                    linkedMapOf(
                        "source" to SOURCE_MUTATION,
                        "removes" to listOf(linkedMapOf("parentId" to host, "id" to before)),
                        "adds" to emptyList<Any?>(),
                        "texts" to emptyList<Any?>(),
                        "attributes" to emptyList<Any?>(),
                    ),
                    timestamp,
                )
                finish(timestamp)
            }
            copy.replace(null)
            copy.placed.clear()
            onTreeWanted?.invoke(guest)
            return
        }
        if (tree == null || host == null) return
        incremental(data, timestamp)
        // A wireframe the guest added, or took out and added again, gets its native view (again).
        guests.natives(copy, timestamp, true)
        finish(timestamp)
    }

    /** A guest left the recording (rule 4): what it showed is taken out. */
    fun guestLeft(
        guest: Any,
        timestamp: Long,
    ) {
        val copy = guests.forget(guest) ?: return
        val before = copy.rootId
        val host = guests.mounts.remove(copy)
        // The wireframe of its view may live on in [tree] for one more reading. It is empty from now on.
        copy.replace(null)
        copy.placed.clear()
        copy.read = emptyList()
        guests.renumber()
        if (tree == null || host == null || before == null) return
        retool()
        incremental(
            linkedMapOf(
                "source" to SOURCE_MUTATION,
                "removes" to listOf(linkedMapOf("parentId" to host, "id" to before)),
                "adds" to emptyList<Any?>(),
                "texts" to emptyList<Any?>(),
                "attributes" to emptyList<Any?>(),
            ),
            timestamp,
        )
        finish(timestamp)
    }

    /** Keeps the meta event that goes with the tree in step with the toolkits on the screen. */
    private fun retool() {
        val about = meta["rrmobile"] as? Map<*, *> ?: return
        val toolkit = guests.toolkit()
        if (about["toolkit"] == toolkit) return
        val changed = LinkedHashMap<String, Any?>(meta)
        changed["rrmobile"] = LinkedHashMap<Any?, Any?>(about).also { it["toolkit"] = toolkit }
        meta = changed
    }

    /** Called on every tick, also when nothing changed: emits what sampling held back. */
    fun tick(timestamp: Long) {
        if (tree == null) return
        held.tick(timestamp)
        finish(timestamp)
    }

    /** A touch interaction, a touch move or a viewport resize, read on the main thread. */
    fun interaction(
        data: Map<String, Any?>,
        timestamp: Long,
    ) {
        if (tree == null) return
        incremental(data, timestamp)
        finish(timestamp)
    }

    /** A custom, annotation or plugin event. These do not count towards a checkout. */
    fun extra(
        type: Int,
        data: Map<String, Any?>,
        timestamp: Long,
    ) {
        val event = Event(type, data, timestamp)
        if (tree == null) early.add(event) else send(event, false)
    }

    private fun incremental(
        data: Map<String, Any?>,
        timestamp: Long,
    ) {
        send(Event(EVENT_INCREMENTAL, data, timestamp), false)
        incrementalSinceSnapshot++
        val nth = options.checkoutEveryNth
        val nms = options.checkoutEveryNms
        val afterEvents = nth != null && incrementalSinceSnapshot >= nth
        val afterTime = nms != null && timestamp - lastSnapshotAt > nms
        if (afterEvents || afterTime) checkoutDue = true
    }

    /**
     * A checkout is written after all the events of one reading, never between them: the tree
     * kept here already holds everything those events say.
     */
    private fun finish(timestamp: Long) {
        if (checkoutDue) writeSnapshot(timestamp, true)
    }

    private fun writeSnapshot(
        timestamp: Long,
        isCheckout: Boolean,
    ) {
        val node = tree ?: return
        for (copy in guests.mounts.keys) guests.settle(copy)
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
    private fun send(
        event: Event,
        isCheckout: Boolean,
    ) {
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

    companion object {
        const val EVENT_FULL_SNAPSHOT = 2
        const val EVENT_INCREMENTAL = 3
        const val EVENT_META = 4
        const val EVENT_CUSTOM = 5
        const val EVENT_PLUGIN = 6
        const val EVENT_ANNOTATION = 8
        const val SOURCE_MUTATION = 0
        const val SOURCE_INTERACTION = 2
        const val SOURCE_SCROLL = 3
        const val SOURCE_RESIZE = 4
        const val SOURCE_INPUT = 5
        const val SOURCE_TOUCH_MOVE = 6
    }
}

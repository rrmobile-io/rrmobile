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

    /** The copy of what each guest shows (feature spec 012, rule 17), by the guest. */
    private val guestTrees = HashMap<Any, GuestTree>()

    /** The guests whose view is in [tree], with the ID of that view's wireframe, in the tree's order. */
    private val mounts = LinkedHashMap<GuestTree, Int>()

    /** Called when the copy of a guest's subtree is of no use and the guest has to hand it over again. */
    var onTreeWanted: ((guest: Any) -> Unit)? = null

    /** The toolkits of the host's own reading, and whether that reading recorded nothing but the views of guests. */
    private var hostToolkit = ""
    private var guestsOnly = false

    init {
        masker.guestTree = { guest -> guestTrees.getOrPut(guest) { GuestTree() } }
    }

    private val sampling = options.sampling

    private var tree: Node? = null
    private var ids: Set<Int> = emptySet()

    /** The IDs of the wireframes of the native views inside what guests show. They are not in [tree]. */
    private var nativeIds: Set<Int> = emptySet()
    private var meta: Map<String, Any?> = emptyMap()

    /** Custom, annotation and plugin events that arrived before the first full snapshot. */
    private val held = ArrayList<Event>()

    private var incrementalSinceSnapshot = 0
    private var lastSnapshotAt = 0L
    private var checkoutDue = false

    private val lastScrollAt = HashMap<Int, Long>()
    private val waitingScrolls = LinkedHashMap<Int, ScrollChange>()

    private class WaitingInput(
        val change: InputChange,
        val since: Long,
    )

    /** With `sampling.input` set to last: the latest value of each input still being edited. */
    private val waitingInputs = LinkedHashMap<Int, WaitingInput>()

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
        ids = collect(node, HashSet())
        this.meta = meta
        hostToolkit = (meta["rrmobile"] as? Map<*, *>)?.get("toolkit") as? String ?: ""
        this.guestsOnly = guestsOnly
        mount(node)
        for (copy in mounts.keys) natives(copy, timestamp, false)
        retool()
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
        hostToolkit = toolkit
        this.guestsOnly = guestsOnly
        mount(node)
        retool()

        if (changes.hasMutation) incremental(changes.mutation(), timestamp)
        rest(changes, timestamp)
        for (copy in mounts.keys) natives(copy, timestamp, true)
        waiting(timestamp)
        finish(timestamp)
    }

    /** The scrolls, the input values and the changes of focus of one comparison, after its UI change. */
    private fun rest(
        changes: Changes,
        timestamp: Long,
    ) {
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
            waitingInputs.remove(id)?.let { if (known(id)) input(it.change, timestamp) }
            if (known(id) && allowed(TouchInteraction.Blur)) {
                incremental(linkedMapOf("source" to SOURCE_INTERACTION, "type" to TouchInteraction.Blur.number, "id" to id), timestamp)
            }
        }
        for (id in changes.focused) {
            if (allowed(TouchInteraction.Focus)) {
                incremental(linkedMapOf("source" to SOURCE_INTERACTION, "type" to TouchInteraction.Focus.number, "id" to id), timestamp)
            }
        }
    }

    private fun known(id: Int): Boolean = id in ids || id in nativeIds

    private fun renumber() {
        val all = HashSet<Int>()
        for (copy in mounts.keys) for (node in copy.placed.values) collect(node, all)
        nativeIds = all
    }

    /**
     * Brings the native views inside a guest's subtree in step with the host's last reading of
     * them (feature spec 012, rule 33). Each hangs under the guest's wireframe that stands for it,
     * for as long as the copy holds that wireframe: a native view whose wireframe the guest took
     * out went with it, and is added again when the wireframe is back. With [emit] what changed
     * goes into the recording; without, only the copy follows, for a snapshot that is about to
     * be written or a subtree that is not in the recording yet.
     */
    private fun natives(
        copy: GuestTree,
        timestamp: Long,
        emit: Boolean,
    ) {
        if (copy.read.isEmpty() && copy.placed.isEmpty()) return
        val changes = Changes()
        val placed = copy.placed.entries.iterator()
        while (placed.hasNext()) {
            val (anchor, was) = placed.next()
            if (copy.read.any { it.anchor == anchor }) continue
            // No longer named by the guest, or no longer on the screen.
            if (copy.has(anchor) && copy.has(was.id)) changes.removes.add(linkedMapOf("parentId" to anchor, "id" to was.id))
            placed.remove()
        }
        var frozen: ArrayList<NativeNode>? = null
        for ((index, native) in copy.read.withIndex()) {
            val anchor = native.anchor
            if (!copy.has(anchor)) {
                copy.placed.remove(anchor)
                continue
            }
            val was = copy.placed[anchor]?.takeIf { copy.has(it.id) }
            // Nothing was read since: only a wireframe the guest took out and put back needs its native view again.
            if (was === native.node) continue
            // An ignored input stays as it was recorded until the next full snapshot.
            val node = if (was != null && emit) Ignored.freeze(was, native.node) else native.node
            if (was == null || was.id != node.id || was.type != node.type) {
                if (was != null) changes.removes.add(linkedMapOf("parentId" to anchor, "id" to was.id))
                changes.adds.add(linkedMapOf("parentId" to anchor, "nextId" to null, "node" to node.toMap()))
            } else {
                val inside = Differ.diff(was, node)
                changes.removes.addAll(inside.removes)
                changes.adds.addAll(inside.adds)
                changes.texts.addAll(inside.texts)
                changes.attributes.addAll(inside.attributes)
                changes.inputs.addAll(inside.inputs)
                changes.scrolls.addAll(inside.scrolls)
                changes.focused.addAll(inside.focused)
                changes.blurred.addAll(inside.blurred)
            }
            copy.placed[anchor] = node
            if (node !== native.node) (frozen ?: ArrayList(copy.read).also { frozen = it })[index] = NativeNode(anchor, node)
        }
        frozen?.let { copy.read = it }
        renumber()
        if (changes.hasMutation) {
            val data = changes.mutation()
            copy.apply(data)
            if (emit) incremental(data, timestamp)
        }
        if (emit) rest(changes, timestamp)
    }

    /**
     * Writes each native view into the copy as it is now, for a full snapshot: the copy follows
     * the UI changes of a native view, and not its scroll positions and input values.
     */
    private fun settle(copy: GuestTree) {
        if (copy.placed.isEmpty()) return
        val removes = ArrayList<Map<String, Any?>>()
        val adds = ArrayList<Map<String, Any?>>()
        for ((anchor, node) in copy.placed) {
            if (!copy.has(anchor)) continue
            if (copy.has(node.id)) removes.add(linkedMapOf("parentId" to anchor, "id" to node.id))
            adds.add(linkedMapOf("parentId" to anchor, "nextId" to null, "node" to node.toMap()))
        }
        if (adds.isEmpty()) return
        copy
            .apply(
                linkedMapOf(
                    "source" to SOURCE_MUTATION,
                    "removes" to removes,
                    "adds" to adds,
                    "texts" to emptyList<Any?>(),
                    "attributes" to emptyList<Any?>(),
                ),
            )
    }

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
        val copy = guestTrees.getOrPut(guest) { GuestTree() }
        val before = copy.rootId
        copy.replace(node)
        copy.toolkit = toolkit
        // The native views inside the old subtree went with it. They are in the new one from the start.
        copy.placed.clear()
        val host = mounts[copy]
        if (tree == null || host == null) return
        natives(copy, timestamp, false)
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
        val copy = guestTrees[guest] ?: return
        if (copy.isEmpty) return
        val before = copy.rootId
        copy.apply(data)
        val host = mounts[copy]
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
        natives(copy, timestamp, true)
        finish(timestamp)
    }

    /** A guest left the recording (rule 4): what it showed is taken out. */
    fun guestLeft(
        guest: Any,
        timestamp: Long,
    ) {
        val copy = guestTrees.remove(guest) ?: return
        val before = copy.rootId
        val host = mounts.remove(copy)
        // The wireframe of its view may live on in [tree] for one more reading. It is empty from now on.
        copy.replace(null)
        copy.placed.clear()
        copy.read = emptyList()
        renumber()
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

    /** Finds the views of guests in the tree that was just read. */
    private fun mount(node: Node) {
        if (guestTrees.isEmpty()) {
            if (mounts.isNotEmpty()) mounts.clear()
            return
        }
        mounts.clear()
        find(node)
    }

    private fun find(node: Node) {
        node.guest?.let {
            mounts[it] = node.id
            it.read = node.natives ?: emptyList()
        }
        for (child in node.children) find(child)
    }

    /**
     * The meta event's `toolkit`: the host's, then each guest's, joined by `+`. A screen whose
     * only native content is the view of a guest has the guest's alone (rule 49).
     */
    private fun toolkit(): String {
        var guests: ArrayList<String>? = null
        for (copy in mounts.keys) {
            val name = copy.toolkit
            if (name.isEmpty() || copy.isEmpty) continue
            val list = guests ?: ArrayList<String>().also { guests = it }
            if (name !in list) list.add(name)
        }
        val list = guests ?: return hostToolkit
        return if (guestsOnly) list.joinToString("+") else (listOf(hostToolkit) + list).joinToString("+")
    }

    /** Keeps the meta event that goes with the tree in step with the toolkits on the screen. */
    private fun retool() {
        val about = meta["rrmobile"] as? Map<*, *> ?: return
        val toolkit = toolkit()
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
        if (tree == null) held.add(event) else send(event, false)
    }

    private fun waiting(timestamp: Long) {
        if (waitingScrolls.isNotEmpty()) {
            val entries = waitingScrolls.entries.iterator()
            while (entries.hasNext()) {
                val (id, scroll) = entries.next()
                if (!known(id)) {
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
                if (!known(id)) {
                    entries.remove()
                } else if (waiting.change.isSlider && timestamp - waiting.since >= SLIDER_SETTLE_MS) {
                    // A slider has no focus to lose. It is done when it has stopped moving.
                    entries.remove()
                    input(waiting.change, timestamp)
                }
            }
        }
    }

    private fun scroll(
        scroll: ScrollChange,
        timestamp: Long,
    ) {
        lastScrollAt[scroll.id] = timestamp
        incremental(linkedMapOf("source" to SOURCE_SCROLL, "id" to scroll.id, "x" to scroll.x, "y" to scroll.y), timestamp)
    }

    private fun input(
        input: InputChange,
        timestamp: Long,
    ) {
        incremental(
            linkedMapOf("source" to SOURCE_INPUT, "id" to input.id, "text" to input.text, "isChecked" to input.isChecked),
            timestamp,
        )
    }

    private fun allowed(interaction: TouchInteraction): Boolean =
        sampling.touchInteraction && sampling.touchInteractions[interaction] != false

    private fun incremental(
        data: Map<String, Any?>,
        timestamp: Long,
    ) {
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

    private fun writeSnapshot(
        timestamp: Long,
        isCheckout: Boolean,
    ) {
        val node = tree ?: return
        for (copy in mounts.keys) settle(copy)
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

    private fun collect(
        node: Node,
        into: HashSet<Int>,
    ): HashSet<Int> {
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
        const val SOURCE_MUTATION = 0
        const val SOURCE_INTERACTION = 2
        const val SOURCE_SCROLL = 3
        const val SOURCE_RESIZE = 4
        const val SOURCE_INPUT = 5
        const val SOURCE_TOUCH_MOVE = 6
        private const val SLIDER_SETTLE_MS = 300L
    }
}

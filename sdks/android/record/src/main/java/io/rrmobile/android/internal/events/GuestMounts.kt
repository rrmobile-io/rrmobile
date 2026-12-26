package io.rrmobile.android.internal.events

import io.rrmobile.android.internal.NativeNode
import io.rrmobile.android.internal.Node

/**
 * What the guests of a recording show (feature spec 012): the copy of each one's subtree, and
 * the wireframe of its view in the host's tree. Background thread only.
 */
internal class GuestMounts(
    private val incremental: (data: Map<String, Any?>, timestamp: Long) -> Unit,
    /** Emits the scrolls, the input values and the changes of focus of a comparison. */
    private val rest: (changes: Changes, timestamp: Long) -> Unit,
) {
    /** The copy of what each guest shows (feature spec 012, rule 17), by the guest. */
    private val guestTrees = HashMap<Any, GuestTree>()

    /** The guests whose view is in the host's tree, with the ID of that view's wireframe, in the tree's order. */
    val mounts = LinkedHashMap<GuestTree, Int>()

    /** The toolkits of the host's own reading, and whether that reading recorded nothing but the views of guests. */
    var hostToolkit = ""
    var guestsOnly = false

    /** The IDs of the wireframes of the native views inside what guests show. They are not in the host's tree. */
    var nativeIds: Set<Int> = emptySet()
        private set

    /** The copy of what [guest] shows. */
    fun copyOf(guest: Any): GuestTree = guestTrees.getOrPut(guest) { GuestTree() }

    /** The same, or null for a guest that is not known. */
    fun knownCopyOf(guest: Any): GuestTree? = guestTrees[guest]

    fun forget(guest: Any): GuestTree? = guestTrees.remove(guest)

    fun renumber() {
        val all = HashSet<Int>()
        for (copy in mounts.keys) for (node in copy.placed.values) collectIds(node, all)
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
    fun natives(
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
    fun settle(copy: GuestTree) {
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
                    "source" to Pipeline.SOURCE_MUTATION,
                    "removes" to removes,
                    "adds" to adds,
                    "texts" to emptyList<Any?>(),
                    "attributes" to emptyList<Any?>(),
                ),
            )
    }

    /** Finds the views of guests in the tree that was just read. */
    fun mount(node: Node) {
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
    fun toolkit(): String {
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
}

/** Adds the ID of [node] and of everything inside it to [into]. */
internal fun collectIds(
    node: Node,
    into: HashSet<Int>,
): HashSet<Int> {
    into.add(node.id)
    for (child in node.children) collectIds(child, into)
    return into
}

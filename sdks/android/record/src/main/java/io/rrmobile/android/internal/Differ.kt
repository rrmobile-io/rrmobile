package io.rrmobile.android.internal

/** What changed between two readings of the UI, sorted by the event each change goes into. */
internal class Changes {
    val removes = ArrayList<Map<String, Any?>>()
    val adds = ArrayList<Map<String, Any?>>()
    val texts = ArrayList<Map<String, Any?>>()
    val attributes = ArrayList<Map<String, Any?>>()
    val inputs = ArrayList<InputChange>()
    val scrolls = ArrayList<ScrollChange>()

    /** Inputs that gained and lost focus. */
    val focused = ArrayList<Int>()
    val blurred = ArrayList<Int>()

    /** The ID of every wireframe in the new reading. */
    var ids: Set<Int> = emptySet()

    val hasMutation: Boolean
        get() = removes.isNotEmpty() || adds.isNotEmpty() || texts.isNotEmpty() || attributes.isNotEmpty()

    /** The `data` of a UI change event. All four lists are always present. */
    fun mutation(): Map<String, Any?> =
        linkedMapOf(
            "source" to 0,
            "removes" to removes,
            "adds" to adds,
            "texts" to texts,
            "attributes" to attributes,
        )
}

internal class InputChange(
    val id: Int,
    val text: String,
    val isChecked: Boolean,
    /** True for a text input, whose editing ends when it loses focus. False for a control. */
    val isText: Boolean,
    /** True for a slider, which passes through many values while it is dragged. */
    val isSlider: Boolean,
)

internal class ScrollChange(
    val id: Int,
    val x: Float,
    val y: Float,
)

/**
 * Compares two wireframe trees and says what a reader has to do to turn the first into the
 * second, in the terms of specs/format/events.md. It knows nothing about Android, so it is
 * tested on the JVM.
 */
internal object Differ {
    private class Entry(
        val node: Node,
        val parent: Int,
        val index: Int,
    )

    fun diff(
        old: Node,
        new: Node,
    ): Changes {
        val before = HashMap<Int, Entry>()
        val after = HashMap<Int, Entry>()
        val changes = Changes()
        val wasFocused = HashSet<Int>()
        val isFocused = ArrayList<Int>()
        index(old, 0, 0, before) { wasFocused.add(it) }
        index(new, 0, 0, after) { isFocused.add(it) }
        changes.ids = after.keys

        // A wireframe that changed parent or type, or its place among its siblings, is removed
        // and added again with the same ID.
        val moved = HashSet<Int>()
        for ((id, entry) in after) {
            val was = before[id] ?: continue
            // So is the view of a guest when another guest draws in it: what is added then holds the
            // new guest's wireframes (feature spec 012, rule 19).
            if (was.parent != entry.parent || was.node.type != entry.node.type || was.node.guest !== entry.node.guest) moved.add(id)
        }
        for ((id, entry) in after) {
            if (entry.node.children.size > 1 && before.containsKey(id)) reordered(entry.node, before, moved)
        }

        removes(old, after, moved, changes)
        walk(new, before, moved, changes)

        for (id in wasFocused) if (!isFocused.contains(id)) changes.blurred.add(id)
        for (id in isFocused) if (!wasFocused.contains(id)) changes.focused.add(id)
        return changes
    }

    private fun index(
        node: Node,
        parent: Int,
        position: Int,
        into: HashMap<Int, Entry>,
        focused: (Int) -> Unit,
    ) {
        into[node.id] = Entry(node, parent, position)
        if (node.focused) focused(node.id)
        val children = node.children
        for (i in children.indices) index(children[i], node.id, i, into, focused)
    }

    /**
     * Finds the children of [parent] that are not in the order they were in. The longest run
     * that kept its order stays, so moving one row of a list re-adds one wireframe, not all.
     */
    private fun reordered(
        parent: Node,
        before: HashMap<Int, Entry>,
        moved: HashSet<Int>,
    ) {
        val stayed = ArrayList<Node>()
        for (child in parent.children) {
            val was = before[child.id] ?: continue
            if (was.parent == parent.id && child.id !in moved) stayed.add(child)
        }
        if (stayed.size < 2) return
        var inOrder = true
        for (i in 1 until stayed.size) {
            if (before.getValue(stayed[i].id).index < before.getValue(stayed[i - 1].id).index) {
                inOrder = false
                break
            }
        }
        if (inOrder) return
        // Longest increasing run of old positions.
        val size = stayed.size
        val positions = IntArray(size) { before.getValue(stayed[it].id).index }
        val tails = IntArray(size)
        val previous = IntArray(size) { -1 }
        var length = 0
        for (i in 0 until size) {
            var low = 0
            var high = length
            while (low < high) {
                val middle = (low + high) ushr 1
                if (positions[tails[middle]] < positions[i]) low = middle + 1 else high = middle
            }
            if (low > 0) previous[i] = tails[low - 1]
            tails[low] = i
            if (low == length) length++
        }
        val keep = BooleanArray(size)
        var at = if (length > 0) tails[length - 1] else -1
        while (at >= 0) {
            keep[at] = true
            at = previous[at]
        }
        for (i in 0 until size) if (!keep[i]) moved.add(stayed[i].id)
    }

    /** Lists the wireframes that left. Removing one removes everything inside it. */
    private fun removes(
        node: Node,
        after: HashMap<Int, Entry>,
        moved: HashSet<Int>,
        changes: Changes,
    ) {
        for (child in node.children) {
            if (!after.containsKey(child.id) || child.id in moved) {
                changes.removes.add(linkedMapOf("parentId" to node.id, "id" to child.id))
            } else {
                removes(child, after, moved, changes)
            }
        }
    }

    /**
     * [node] is in both trees, at the same place. Children are visited from the last to the
     * first, so the sibling an added wireframe names in `nextId` is already there.
     */
    private fun walk(
        node: Node,
        before: HashMap<Int, Entry>,
        moved: HashSet<Int>,
        changes: Changes,
    ) {
        properties(before.getValue(node.id).node, node, changes)
        val children = node.children
        for (i in children.indices.reversed()) {
            val child = children[i]
            if (!before.containsKey(child.id) || child.id in moved) {
                changes.adds.add(
                    linkedMapOf(
                        "parentId" to node.id,
                        "nextId" to children.getOrNull(i + 1)?.id,
                        "node" to child.toMap(),
                    ),
                )
            } else {
                walk(child, before, moved, changes)
            }
        }
    }

    private fun properties(
        was: Node,
        node: Node,
        changes: Changes,
    ) {
        val old = was.props
        val new = node.props
        if (old == new) return
        var attributes: LinkedHashMap<String, Any?>? = null
        var scrolled = false

        fun attribute(
            key: String,
            value: Any?,
        ) {
            (attributes ?: LinkedHashMap<String, Any?>().also { attributes = it })[key] = value
        }
        for ((key, value) in new) {
            val previous = old[key]
            if (previous == value) continue
            when {
                key == "text" && node.type == Wireframe.TYPE_TEXT -> {
                    changes.texts.add(linkedMapOf("id" to node.id, "value" to value))
                }

                key == "value" && node.type == Wireframe.TYPE_INPUT -> {
                    if (!node.ignored) changes.inputs.add(InputChange(node.id, value.toString(), false, isText = true, isSlider = false))
                }

                key == "value" && node.type == Wireframe.TYPE_SLIDER -> {
                    if (!node.ignored) changes.inputs.add(InputChange(node.id, Json.write(value), false, isText = false, isSlider = true))
                }

                key == "checked" -> {
                    if (!node.ignored) changes.inputs.add(InputChange(node.id, "", value == true, isText = false, isSlider = false))
                }

                // A scrolling wireframe that moved its content scrolled. A view that was none and
                // has a scroll position now became one, which is a change to the view itself: an
                // Android view is one from the first time it scrolls (feature spec 007, rule 31).
                key == "scrollX" || key == "scrollY" -> {
                    if (old.containsKey(key)) scrolled = true else attribute(key, value)
                }

                key == "style" -> {
                    attribute("style", style(previous as? Map<*, *>, value as? Map<*, *>))
                }

                else -> {
                    attribute(key, value)
                }
            }
        }
        for (key in old.keys) {
            if (new.containsKey(key)) continue
            when (key) {
                "style" -> attribute("style", style(old[key] as? Map<*, *>, null))

                // A property set to null is removed from the wireframe.
                else -> attribute(key, null)
            }
        }
        if (scrolled) {
            changes.scrolls.add(ScrollChange(node.id, new["scrollX"] as? Float ?: 0f, new["scrollY"] as? Float ?: 0f))
        }
        attributes?.let { changes.attributes.add(linkedMapOf("id" to node.id, "attributes" to it)) }
    }

    /** Style is merged one key at a time: only the keys that changed, and null for one that went away. */
    private fun style(
        old: Map<*, *>?,
        new: Map<*, *>?,
    ): Map<String, Any?> {
        val changed = LinkedHashMap<String, Any?>()
        if (new != null) for ((key, value) in new) if (old?.get(key) != value) changed[key.toString()] = value
        if (old != null) for (key in old.keys) if (new == null || !new.containsKey(key)) changed[key.toString()] = null
        return changed
    }
}

/**
 * Keeps an ignored input as it was recorded (specs/api/privacy.md, "Ignore"). Changes to the value
 * of an ignored input are not recorded, and its value shows in more than its `value`: a slider's
 * thumb sits where the value puts it, a switch's thumb and a check box's mark change with it, a
 * toggle button's text and background do, a hint goes when something is typed. So an ignored
 * wireframe that was in the last tree keeps everything it was recorded with, inside it included,
 * and takes only its new place and size, and the focus of what is inside it. A full snapshot
 * records it as it is then. It knows nothing about Android, so it is tested on the JVM.
 */
internal object Ignored {
    private val PLACE = arrayOf("x", "y", "width", "height")

    /** [new], with each ignored wireframe that [old] has, of the same type, as it is in [old]. */
    fun freeze(
        old: Node,
        new: Node,
    ): Node {
        val was = HashMap<Int, Node>()
        collect(old, was)
        if (was.isEmpty()) return new
        val keep = HashMap<Int, Node>()
        val elsewhere = HashSet<Int>()
        scan(new, was, keep, elsewhere)
        if (keep.isEmpty()) return new
        return rebuild(new, keep, elsewhere)
    }

    private fun collect(
        node: Node,
        into: HashMap<Int, Node>,
    ) {
        if (node.ignored) into[node.id] = node
        for (child in node.children) collect(child, into)
    }

    /**
     * Finds the wireframes of [node] that are kept as they were, and the IDs of every other
     * wireframe of the new tree: a part kept from before must not stand beside one of those.
     */
    private fun scan(
        node: Node,
        was: HashMap<Int, Node>,
        keep: HashMap<Int, Node>,
        elsewhere: HashSet<Int>,
    ) {
        val before = was[node.id]
        if (node.ignored && before != null && before.type == node.type) {
            keep[node.id] = before
            return
        }
        elsewhere.add(node.id)
        for (child in node.children) scan(child, was, keep, elsewhere)
    }

    private fun rebuild(
        node: Node,
        keep: HashMap<Int, Node>,
        elsewhere: HashSet<Int>,
    ): Node {
        keep[node.id]?.let { return kept(node, it, elsewhere) }
        var children: ArrayList<Node>? = null
        for ((index, child) in node.children.withIndex()) {
            val next = rebuild(child, keep, elsewhere)
            if (next !== child) (children ?: ArrayList(node.children).also { children = it })[index] = next
        }
        val changed = children ?: return node
        return Node(node.id, node.type, node.props, changed, node.ignored, node.focused).also { it.guest = node.guest }
    }

    /** [before] in the place of [now], with the focus of what is inside [now]. */
    private fun kept(
        now: Node,
        before: Node,
        elsewhere: HashSet<Int>,
    ): Node {
        val props = LinkedHashMap(before.props)
        for (key in PLACE) {
            val value = now.props[key]
            if (value != null) props[key] = value else props.remove(key)
        }
        val focused = HashMap<Int, Boolean>()
        focus(now, focused)
        val children = before.children.mapNotNull { child -> if (anyIn(child, elsewhere)) null else refocus(child, focused) }
        return Node(now.id, now.type, props, children, true, now.focused)
    }

    private fun focus(
        node: Node,
        into: HashMap<Int, Boolean>,
    ) {
        for (child in node.children) {
            if (child.focused) into[child.id] = true
            focus(child, into)
        }
    }

    /** [node] with the focus the new reading gives each wireframe in it. */
    private fun refocus(
        node: Node,
        focused: HashMap<Int, Boolean>,
    ): Node {
        val now = focused[node.id] == true
        var children: ArrayList<Node>? = null
        for ((index, child) in node.children.withIndex()) {
            val next = refocus(child, focused)
            if (next !== child) (children ?: ArrayList(node.children).also { children = it })[index] = next
        }
        if (now == node.focused && children == null) return node
        return Node(node.id, node.type, node.props, children ?: node.children, node.ignored, now)
    }

    private fun anyIn(
        node: Node,
        ids: HashSet<Int>,
    ): Boolean {
        if (node.id in ids) return true
        for (child in node.children) if (anyIn(child, ids)) return true
        return false
    }
}

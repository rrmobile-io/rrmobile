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
    fun mutation(): Map<String, Any?> = linkedMapOf(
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

internal class ScrollChange(val id: Int, val x: Float, val y: Float)

/**
 * Compares two wireframe trees and says what a reader has to do to turn the first into the
 * second, in the terms of specs/format/events.md. It knows nothing about Android, so it is
 * tested on the JVM.
 */
internal object Differ {
    private class Entry(val node: Node, val parent: Int, val index: Int)

    fun diff(old: Node, new: Node): Changes {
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
            if (was.parent != entry.parent || was.node.type != entry.node.type) moved.add(id)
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

    private fun index(node: Node, parent: Int, position: Int, into: HashMap<Int, Entry>, focused: (Int) -> Unit) {
        into[node.id] = Entry(node, parent, position)
        if (node.focused) focused(node.id)
        val children = node.children
        for (i in children.indices) index(children[i], node.id, i, into, focused)
    }

    /**
     * Finds the children of [parent] that are not in the order they were in. The longest run
     * that kept its order stays, so moving one row of a list re-adds one wireframe, not all.
     */
    private fun reordered(parent: Node, before: HashMap<Int, Entry>, moved: HashSet<Int>) {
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
    private fun removes(node: Node, after: HashMap<Int, Entry>, moved: HashSet<Int>, changes: Changes) {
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
    private fun walk(node: Node, before: HashMap<Int, Entry>, moved: HashSet<Int>, changes: Changes) {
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

    private fun properties(was: Node, node: Node, changes: Changes) {
        val old = was.props
        val new = node.props
        if (old == new) return
        var attributes: LinkedHashMap<String, Any?>? = null
        var scrolled = false
        fun attribute(key: String, value: Any?) {
            (attributes ?: LinkedHashMap<String, Any?>().also { attributes = it })[key] = value
        }
        for ((key, value) in new) {
            val previous = old[key]
            if (previous == value) continue
            when {
                key == "text" && node.type == Wireframe.TYPE_TEXT -> changes.texts.add(linkedMapOf("id" to node.id, "value" to value))
                key == "value" && node.type == Wireframe.TYPE_INPUT ->
                    if (!node.ignored) changes.inputs.add(InputChange(node.id, value.toString(), false, isText = true, isSlider = false))
                key == "value" && node.type == Wireframe.TYPE_SLIDER ->
                    if (!node.ignored) changes.inputs.add(InputChange(node.id, Json.write(value), false, isText = false, isSlider = true))
                key == "checked" ->
                    if (!node.ignored) changes.inputs.add(InputChange(node.id, "", value == true, isText = false, isSlider = false))
                // A scrolling wireframe that moved its content scrolled. A view that was none and
                // has a scroll position now became one, which is a change to the view itself: an
                // Android view is one from the first time it scrolls (feature spec 007, rule 31).
                key == "scrollX" || key == "scrollY" -> if (old.containsKey(key)) scrolled = true else attribute(key, value)
                key == "style" -> attribute("style", style(previous as? Map<*, *>, value as? Map<*, *>))
                else -> attribute(key, value)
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
    private fun style(old: Map<*, *>?, new: Map<*, *>?): Map<String, Any?> {
        val changed = LinkedHashMap<String, Any?>()
        if (new != null) for ((key, value) in new) if (old?.get(key) != value) changed[key.toString()] = value
        if (old != null) for (key in old.keys) if (new == null || !new.containsKey(key)) changed[key.toString()] = null
        return changed
    }
}

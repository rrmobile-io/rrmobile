package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi

/** What changed between two readings, as the events of specs/format/events.md need it. */
@RRMobileInternalApi
public class Changes {
    public val removes: MutableList<Map<String, Any?>> = ArrayList()
    public val adds: MutableList<Map<String, Any?>> = ArrayList()
    public val texts: MutableList<Map<String, Any?>> = ArrayList()
    public val attributes: MutableList<Map<String, Any?>> = ArrayList()

    /** Scroll events' data, without `source`: `id`, `x`, `y`. */
    public val scrolls: MutableList<Map<String, Any?>> = ArrayList()

    /** Input events' data, without `source`: `id`, `text`, `isChecked`. */
    public val inputs: MutableList<Map<String, Any?>> = ArrayList()

    /** Which of [inputs] are text inputs, whose editing ends when they lose focus, and which are sliders. */
    public val textInputs: MutableSet<Int> = HashSet()
    public val sliders: MutableSet<Int> = HashSet()

    /** The inputs that gained focus and the ones that lost it, by their IDs. */
    public val focused: MutableList<Int> = ArrayList()
    public val blurred: MutableList<Int> = ArrayList()

    public val hasUiChange: Boolean
        get() = removes.isNotEmpty() || adds.isNotEmpty() || texts.isNotEmpty() || attributes.isNotEmpty()
}

/**
 * Compares two readings (specs/format/events.md, "UI change").
 *
 * A wireframe that left, or that moved to another parent or to another place among its
 * siblings, is removed; one that arrived or moved is added with everything inside it. A value
 * of an input or a control is an input event, and a scroll position a scroll event.
 */
@RRMobileInternalApi
public object Differ {
    private class Place(
        val node: Wireframe,
        val parentId: Int,
    )

    /**
     * Keeps every ignored input of [new] as [old] recorded it, with what it holds: only its
     * place and size follow the view (specs/api/privacy.md, "Ignore", rule 5). A full snapshot
     * is made from a reading this has not been called on.
     */
    public fun holdIgnored(
        old: Wireframe,
        new: Wireframe,
    ) {
        val recorded = HashMap<Int, Wireframe>()

        fun collect(node: Wireframe) {
            if (node.ignored) recorded[node.id] = node
            for (child in node.children) collect(child)
        }
        collect(old)
        if (recorded.isEmpty()) return

        fun hold(node: Wireframe) {
            for (index in node.children.indices) {
                val child = node.children[index]
                val before = if (child.ignored) recorded[child.id] else null
                if (before == null) {
                    hold(child)
                    continue
                }
                val held = Wireframe(before.id, before.type)
                held.x = child.x
                held.y = child.y
                held.width = child.width
                held.height = child.height
                held.props.putAll(before.props)
                held.style.putAll(before.style)
                val focused = HashSet<Int>()
                collectFocus(child, focused)
                held.children.addAll(before.children.map { refocused(it, focused) })
                held.ignored = true
                held.focused = child.focused
                node.children[index] = held
            }
        }
        hold(new)
    }

    /** [node] as it was recorded, with the focus that the new reading found: the input of a text field is inside its view. */
    private fun refocused(
        node: Wireframe,
        focused: Set<Int>,
    ): Wireframe {
        val children = node.children.map { refocused(it, focused) }
        val same = node.focused == (node.id in focused) && children.indices.all { children[it] === node.children[it] }
        if (same) return node
        val copy = Wireframe(node.id, node.type)
        copy.x = node.x
        copy.y = node.y
        copy.width = node.width
        copy.height = node.height
        copy.props.putAll(node.props)
        copy.style.putAll(node.style)
        copy.children.addAll(children)
        copy.ignored = node.ignored
        copy.focused = node.id in focused
        return copy
    }

    public fun diff(
        old: Wireframe,
        new: Wireframe,
    ): Changes {
        val changes = Changes()
        val before = HashMap<Int, Place>()
        index(old, 0, before)
        val after = HashMap<Int, Place>()
        index(new, 0, after)

        // A wireframe is re-added when it is new, moved to another parent, or changed its place.
        val readd = HashSet<Int>()
        for ((id, place) in after) {
            val was = before[id]
            if (was == null || was.parentId != place.parentId || was.node.type != place.node.type) readd.add(id)
        }
        for ((id, place) in after) {
            val was = before[id] ?: continue
            if (id in readd) continue
            reordered(was.node, place.node, after, readd)
        }

        collectRemoves(old, 0, after, readd, changes)
        collectAdds(new, readd, changes)
        collectUpdates(new, before, readd, changes)
        collectFocusChanges(before, after, changes)
        return changes
    }

    private fun collectFocusChanges(
        before: Map<Int, Place>,
        after: Map<Int, Place>,
        changes: Changes,
    ) {
        // An input that left the screen with the focus lost it, and one that arrives with it gained it.
        for ((id, place) in before) if (place.node.focused && after[id]?.node?.focused != true) changes.blurred.add(id)
        for ((id, place) in after) if (place.node.focused && before[id]?.node?.focused != true) changes.focused.add(id)
    }

    private fun index(
        node: Wireframe,
        parentId: Int,
        into: MutableMap<Int, Place>,
    ) {
        into[node.id] = Place(node, parentId)
        for (child in node.children) index(child, node.id, into)
    }

    /** Among the children a parent keeps, finds the fewest that changed their place. */
    private fun reordered(
        old: Wireframe,
        new: Wireframe,
        after: Map<Int, Place>,
        readd: MutableSet<Int>,
    ) {
        val oldOrder = HashMap<Int, Int>()
        var position = 0
        for (child in old.children) {
            val now = after[child.id]
            if (now != null && now.parentId == new.id) oldOrder[child.id] = position++
        }
        val kept = new.children.filter { it.id in oldOrder && it.id !in readd }
        if (kept.size < 2) return
        val sequence = IntArray(kept.size) { oldOrder.getValue(kept[it].id) }
        var inOrder = true
        for (i in 1 until sequence.size) if (sequence[i] < sequence[i - 1]) inOrder = false
        if (inOrder) return
        // The longest run that kept its order stays; the others are removed and added.
        val length = IntArray(sequence.size) { 1 }
        val previous = IntArray(sequence.size) { -1 }
        var best = 0
        for (i in sequence.indices) {
            for (j in 0 until i) {
                if (sequence[j] < sequence[i] && length[j] + 1 > length[i]) {
                    length[i] = length[j] + 1
                    previous[i] = j
                }
            }
            if (length[i] > length[best]) best = i
        }
        val stays = HashSet<Int>()
        var at = best
        while (at >= 0) {
            stays.add(at)
            at = previous[at]
        }
        for (i in kept.indices) if (i !in stays) readd.add(kept[i].id)
    }

    private fun collectRemoves(
        node: Wireframe,
        parentId: Int,
        after: Map<Int, Place>,
        readd: Set<Int>,
        changes: Changes,
    ) {
        if (parentId != 0 && (node.id !in after || node.id in readd)) {
            changes.removes.add(linkedMapOf("parentId" to parentId, "id" to node.id))
            return
        }
        for (child in node.children) collectRemoves(child, node.id, after, readd, changes)
    }

    /** Adds are listed so that the sibling an add names in `nextId` is on the page before it. */
    private fun collectAdds(
        node: Wireframe,
        readd: Set<Int>,
        changes: Changes,
    ) {
        for (i in node.children.indices.reversed()) {
            val child = node.children[i]
            if (child.id in readd) {
                val next = node.children.getOrNull(i + 1)
                changes.adds.add(linkedMapOf("parentId" to node.id, "nextId" to next?.id, "node" to child.toMap()))
            } else {
                collectAdds(child, readd, changes)
            }
        }
    }

    private fun collectUpdates(
        node: Wireframe,
        before: Map<Int, Place>,
        readd: Set<Int>,
        changes: Changes,
    ) {
        if (node.id in readd) return
        val was = before[node.id]?.node
        if (was != null) update(was, node, changes)
        for (child in node.children) collectUpdates(child, before, readd, changes)
    }

    private fun update(
        old: Wireframe,
        new: Wireframe,
        changes: Changes,
    ) {
        val changed = LinkedHashMap<String, Any?>()
        if (Wireframe.point(old.x) != Wireframe.point(new.x)) changed["x"] = Wireframe.point(new.x)
        if (Wireframe.point(old.y) != Wireframe.point(new.y)) changed["y"] = Wireframe.point(new.y)
        if (Wireframe.point(old.width) != Wireframe.point(new.width)) changed["width"] = Wireframe.point(new.width)
        if (Wireframe.point(old.height) != Wireframe.point(new.height)) changed["height"] = Wireframe.point(new.height)

        var scrolled = false
        var valueChanged = false
        for (key in old.props.keys + new.props.keys) {
            val before = old.props[key]
            val after = new.props[key]
            if (before == after) continue
            when {
                key == "scrollX" || key == "scrollY" -> scrolled = true
                key == "text" && new.type == "text" -> changes.texts.add(linkedMapOf("id" to new.id, "value" to after))
                isValue(new.type, key) -> valueChanged = true
                else -> changed[key] = after
            }
        }
        if (scrolled) {
            changes.scrolls.add(
                linkedMapOf("id" to new.id, "x" to (new.props["scrollX"] ?: 0), "y" to (new.props["scrollY"] ?: 0)),
            )
        }
        if (valueChanged) {
            val checked = new.props["checked"] as? Boolean
            val text =
                when (val value = new.props["value"]) {
                    null -> ""
                    is String -> value
                    else -> Json.write(value)
                }
            changes.inputs.add(linkedMapOf("id" to new.id, "text" to text, "isChecked" to (checked ?: false)))
            if (new.type == "input") {
                changes.textInputs.add(new.id)
            } else if (new.type == "slider") {
                changes.sliders.add(new.id)
            }
        }

        if (old.style != new.style) {
            val style = LinkedHashMap<String, Any?>()
            for (key in old.style.keys + new.style.keys) {
                if (old.style[key] != new.style[key]) style[key] = new.style[key]
            }
            changed["style"] = style
        }
        if (changed.isNotEmpty()) changes.attributes.add(linkedMapOf("id" to new.id, "attributes" to changed))
    }

    /** The properties whose change is an input event and not a UI change (specs/format/wireframes.md). */
    private fun isValue(
        type: String,
        key: String,
    ): Boolean =
        when (type) {
            "input" -> key == "value"
            "checkbox", "radio", "switch" -> key == "checked"
            "slider" -> key == "value"
            else -> false
        }
}

private fun collectFocus(
    node: Wireframe,
    into: MutableSet<Int>,
) {
    if (node.focused) into.add(node.id)
    for (child in node.children) collectFocus(child, into)
}

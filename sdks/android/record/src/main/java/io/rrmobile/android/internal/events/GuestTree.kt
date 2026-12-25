package io.rrmobile.android.internal.events

import io.rrmobile.android.internal.Json
import io.rrmobile.android.internal.NativeNode
import io.rrmobile.android.internal.Node
import io.rrmobile.android.internal.Wireframe

/**
 * The host's copy of what one guest shows (feature spec 012, rules 17 and 18): the guest's
 * wireframes after masking, as the events emitted so far describe them. The host keeps it so a
 * full snapshot holds the guest's part without asking the guest for it.
 *
 * It is changed by the same rules a reader of the recording follows (specs/format/events.md), so
 * a snapshot written from it says what the events before it said. It knows nothing about
 * Android, so it is tested on the JVM. One pipeline owns it, and only that pipeline's thread
 * touches it.
 */
internal class GuestTree {
    private class Entry(
        val id: Long,
        val idValue: Any?,
        val type: Any?,
        var props: LinkedHashMap<String, Any?>,
    ) {
        var parent: Entry? = null
        val children = ArrayList<Entry>()
    }

    private val byId = HashMap<Long, Entry>()
    private var root: Entry? = null

    /** The guest's toolkit, for the meta event's `toolkit`: `material`, `cupertino` or `flutter`. */
    var toolkit = ""

    /**
     * True when a change named a wireframe this copy does not have. The copy is then of no use
     * until the guest hands over its whole subtree again.
     */
    var broken = false
        private set

    /** The `id` of the subtree's root, as the guest wrote it. Null when the copy is empty. */
    val rootId: Any? get() = root?.idValue

    val isEmpty: Boolean get() = root == null

    /**
     * The native views inside the guest's subtree as the host's last reading found them, and
     * what of each is in the copy now, by the ID of the guest's wireframe it hangs under
     * (feature spec 012, rule 33). [Pipeline] keeps both.
     */
    var read: List<NativeNode> = emptyList()
    val placed = HashMap<Long, Node>()

    /** True while the copy holds a wireframe with [id]. */
    fun has(id: Any?): Boolean = entry(id) != null

    /** Takes [node], a wireframe with everything inside it, as the whole subtree. Null empties the copy. */
    fun replace(node: Map<*, *>?) {
        byId.clear()
        root = null
        broken = false
        if (node == null) return
        root = build(node, null) ?: return fail()
    }

    /** Applies the `data` of one incremental event. Events that change no wireframe change nothing. */
    fun apply(data: Map<*, *>) {
        if (broken) return
        when ((data["source"] as? Number)?.toInt()) {
            Pipeline.SOURCE_MUTATION -> {
                mutation(data)
            }

            Pipeline.SOURCE_SCROLL -> {
                val entry = entry(data["id"]) ?: return fail()
                val x = data["x"]
                val y = data["y"]
                val props = LinkedHashMap(entry.props)
                // A missing one of the two is 0 (specs/format/wireframes.md, Scrolling, rule 1).
                if (props.containsKey("scrollX") || !zero(x)) props["scrollX"] = x
                if (props.containsKey("scrollY") || !zero(y)) props["scrollY"] = y
                entry.props = props
            }

            Pipeline.SOURCE_INPUT -> {
                val entry = entry(data["id"]) ?: return fail()
                val props = LinkedHashMap(entry.props)
                when (entry.type) {
                    Wireframe.TYPE_INPUT -> {
                        props["value"] = data["text"]
                    }

                    // The number written as text (specs/format/events.md, Input).
                    Wireframe.TYPE_SLIDER -> {
                        props["value"] =
                            try {
                                Json.read(data["text"].toString())
                            } catch (_: IllegalArgumentException) {
                                props["value"]
                            }
                    }

                    else -> {
                        props["checked"] = data["isChecked"] == true
                    }
                }
                entry.props = props
            }
        }
    }

    /** The subtree as a wireframe with everything inside it. Null when the copy is empty or broken. */
    fun toMap(): Map<String, Any?>? {
        if (broken) return null
        return map(root ?: return null)
    }

    private fun mutation(data: Map<*, *>) {
        // A reader applies removes first, then adds, then texts, then attributes (UI change, rule 2).
        for (remove in list(data["removes"])) {
            val entry = entry((remove as? Map<*, *>)?.get("id")) ?: return fail()
            val parent = entry.parent ?: return fail()
            parent.children.remove(entry)
            forget(entry)
        }
        for (add in list(data["adds"])) {
            val map = add as? Map<*, *> ?: return fail()
            val parent = entry(map["parentId"]) ?: return fail()
            val node = build(map["node"] as? Map<*, *> ?: return fail(), parent) ?: return fail()
            val nextId = map["nextId"]
            if (nextId == null) {
                parent.children.add(node)
            } else {
                val next = entry(nextId)
                val index = if (next == null) -1 else parent.children.indexOf(next)
                if (index < 0) return fail()
                parent.children.add(index, node)
            }
        }
        for (text in list(data["texts"])) {
            val map = text as? Map<*, *> ?: return fail()
            val entry = entry(map["id"]) ?: return fail()
            entry.props = LinkedHashMap(entry.props).also { it["text"] = map["value"] }
        }
        for (change in list(data["attributes"])) {
            val map = change as? Map<*, *> ?: return fail()
            val entry = entry(map["id"]) ?: return fail()
            val attributes = map["attributes"] as? Map<*, *> ?: continue
            val props = LinkedHashMap(entry.props)
            for ((key, value) in attributes) {
                val name = key.toString()
                when {
                    // Style is merged one key at a time (UI change, rule 3).
                    name == "style" && value is Map<*, *> -> {
                        val style = LinkedHashMap<String, Any?>()
                        (props["style"] as? Map<*, *>)?.forEach { (k, v) -> style[k.toString()] = v }
                        for ((k, v) in value) if (v == null) style.remove(k.toString()) else style[k.toString()] = v
                        if (style.isEmpty()) props.remove("style") else props["style"] = style
                    }

                    // A property set to null is removed from the wireframe.
                    value == null -> {
                        props.remove(name)
                    }

                    else -> {
                        props[name] = value
                    }
                }
            }
            entry.props = props
        }
    }

    private fun build(
        node: Map<*, *>,
        parent: Entry?,
    ): Entry? {
        val idValue = node["id"]
        val id = (idValue as? Number)?.toLong() ?: return null
        val props = LinkedHashMap<String, Any?>()
        var children: List<*>? = null
        for ((key, value) in node) {
            when (val name = key.toString()) {
                "id", "type" -> {}

                "children" -> {
                    children = value as? List<*>
                }

                else -> {
                    props[name] = value
                }
            }
        }
        val entry = Entry(id, idValue, node["type"], props)
        entry.parent = parent
        // A wireframe that is added again with the same ID replaces the one that was there.
        byId.put(id, entry)?.let { old -> if (old.parent != null) old.parent?.children?.remove(old) }
        if (children != null) {
            for (child in children) entry.children.add(build(child as? Map<*, *> ?: return null, entry) ?: return null)
        }
        return entry
    }

    private fun forget(entry: Entry) {
        if (byId[entry.id] === entry) byId.remove(entry.id)
        entry.parent = null
        for (child in entry.children) forget(child)
    }

    private fun map(entry: Entry): Map<String, Any?> {
        val map = LinkedHashMap<String, Any?>(entry.props.size + 3)
        map["id"] = entry.idValue
        map["type"] = entry.type
        map.putAll(entry.props)
        if (entry.children.isNotEmpty()) map["children"] = entry.children.map { map(it) }
        return map
    }

    private fun entry(id: Any?): Entry? {
        val number = (id as? Number)?.toLong() ?: return null
        return byId[number]
    }

    private fun list(value: Any?): List<*> = value as? List<*> ?: emptyList<Any?>()

    private fun zero(value: Any?): Boolean = value == null || (value as? Number)?.toDouble() == 0.0

    private fun fail() {
        broken = true
        byId.clear()
        root = null
    }
}

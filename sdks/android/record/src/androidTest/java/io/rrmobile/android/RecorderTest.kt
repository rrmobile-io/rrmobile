package io.rrmobile.android

import android.app.Application
import android.util.Log
import androidx.activity.ComponentActivity
import androidx.compose.foundation.layout.Column
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.junit4.v2.createAndroidComposeRule
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Rule
import java.util.concurrent.CopyOnWriteArrayList

/** What the instrumented tests share: a screen, a recording of it, and ways to read the events. */
abstract class RecorderTest {
    @get:Rule
    val rule = createAndroidComposeRule<ComponentActivity>()

    protected val application: Application
        get() = InstrumentationRegistry.getInstrumentation().targetContext.applicationContext as Application
    protected val errors = CopyOnWriteArrayList<Throwable>()
    protected val events = CopyOnWriteArrayList<Event>()
    protected val checkouts = CopyOnWriteArrayList<Boolean>()
    protected var stop: StopHandle? = null

    @After
    fun stopRecording() {
        stop?.invoke()
    }

    /** Shows [content] in a column tagged `screen`. */
    protected fun show(content: @Composable () -> Unit) {
        rule.setContent { MaterialTheme { Column(Modifier.testTag("screen")) { content() } } }
        rule.waitForIdle()
    }

    /** Starts a recording and waits for its first full snapshot. */
    protected fun record(options: RecordOptions = RecordOptions()) {
        val handler = options.errorHandler
        val withErrors =
            options.copy {
                errorHandler = {
                    errors += it
                    handler?.invoke(it)
                }
            }
        rule.runOnUiThread {
            stop =
                RRMobile.record(application, withErrors) { event, isCheckout ->
                    events += event
                    checkouts += isCheckout
                }
        }
        waitFor("the first snapshot") { events.size >= 2 }
    }

    /** Ends the recording and forgets its events, so that a test can record the same screen with other options. */
    protected fun startOver() {
        stop?.invoke()
        stop = null
        events.clear()
        checkouts.clear()
    }

    /** Shows [content], records it and returns every wireframe of the first full snapshot. */
    protected fun snapshot(
        name: String,
        options: RecordOptions = RecordOptions(),
        content: @Composable () -> Unit,
    ): List<Map<*, *>> {
        show(content)
        record(options)
        assertEquals(emptyList<Throwable>(), errors.toList())
        log(name, events[1])
        return flatten(events[1].data["node"] as Map<*, *>)
    }

    protected fun log(
        name: String,
        event: Event,
    ) {
        event.toJson().chunked(3000).forEachIndexed { index, part -> Log.i("rrmobile-test", "$name[$index] $part") }
    }

    protected fun waitFor(
        what: String,
        timeoutMs: Long = 5000,
        condition: () -> Boolean,
    ) {
        val end = System.currentTimeMillis() + timeoutMs
        while (!condition()) {
            if (System.currentTimeMillis() >
                end
            ) {
                throw AssertionError("Timed out waiting for $what. Errors: $errors. Events: ${events.takeLast(6)}")
            }
            Thread.sleep(20)
        }
    }

    /** Waits until no event has arrived for [quietMs]. */
    protected fun settle(quietMs: Long = 350) {
        rule.waitForIdle()
        var count = -1
        while (count != events.size) {
            count = events.size
            Thread.sleep(quietMs)
        }
    }

    /** The events that arrived after [mark], which is an earlier `events.size`. */
    protected fun since(mark: Int): List<Event> = events.toList().drop(mark)

    protected fun List<Event>.incremental(source: Int): List<Map<String, Any?>> =
        filter { it.type == 3 && it.data["source"] == source }.map { it.data }

    @Suppress("UNCHECKED_CAST")
    protected fun Map<String, Any?>.list(key: String): List<Map<String, Any?>> = this[key] as List<Map<String, Any?>>

    /** The wireframes of the latest full snapshot. */
    protected fun latestSnapshot(): List<Map<*, *>> = flatten(events.last { it.type == 2 }.data["node"] as Map<*, *>)

    /** Every event's timestamp is at least the one before it. */
    protected fun assertInOrder() {
        val times = events.map { it.timestamp }
        assertEquals("timestamps in order", times.sorted(), times)
    }

    /**
     * The strongest check there is on incremental events: takes a full snapshot now, and expects
     * the snapshot before it, with every event since applied the way a player applies them, to
     * be the same tree. [unrecorded] are the IDs of ignored inputs, whose changes are not events:
     * each is taken from the new snapshot, with everything inside it.
     */
    protected fun assertReplayMatches(
        name: String,
        unrecorded: Set<Any?> = emptySet(),
    ) {
        settle()
        val all = events.toList()
        val from = all.indexOfLast { it.type == 2 }
        RRMobile.takeFullSnapshot()
        waitFor("a full snapshot") { events.size > all.size && events.last().type == 2 }
        val now = events.toList()
        val expected = now.last().data["node"] as Map<*, *>
        val replay = Replay(all[from].data["node"] as Map<*, *>)
        for (event in now.subList(from + 1, now.size - 1)) replay.apply(event)
        for (wireframe in flatten(expected)) {
            if (wireframe["id"] in unrecorded) replay.replace(wireframe)
        }
        val want = canonical(expected)
        val got = canonical(replay.root)
        if (want != got) {
            for (event in now.subList(from, now.size)) log(name, event)
            val at = want.zip(got).indexOfFirst { it.first != it.second }.coerceAtLeast(0)
            throw AssertionError(
                "$name: replay differs at $at\nwant ...${want.drop(maxOf(0, at - 200)).take(500)}\n" +
                    " got ...${got.drop(maxOf(0, at - 200)).take(500)}",
            )
        }
        assertInOrder()
        assertEquals(emptyList<Throwable>(), errors.toList())
    }

    /** One spelling for a tree: sorted keys, every number as a rounded decimal. */
    private fun canonical(value: Any?): String =
        when (value) {
            is Map<*, *> -> {
                value.entries
                    .filter { it.key != "children" || (it.value as List<*>).isNotEmpty() }
                    .sortedBy { it.key.toString() }
                    .joinToString(",", "{", "}") { "${it.key}:${canonical(it.value)}" }
            }

            is List<*> -> {
                value.joinToString(",", "[", "]") { canonical(it) }
            }

            is Number -> {
                (Math.round(value.toDouble() * 100) / 100.0).toString()
            }

            else -> {
                value.toString()
            }
        }

    /** A small player: keeps a tree and applies incremental events to it as specs/format/events.md says. */
    protected inner class Replay(
        snapshot: Map<*, *>,
    ) {
        private val byId = HashMap<Any?, MutableMap<String, Any?>>()
        val root = copy(snapshot)

        fun wireframe(id: Any?): MutableMap<String, Any?> =
            byId[id] ?: throw AssertionError("An event names wireframe $id, which is not in the tree")

        @Suppress("UNCHECKED_CAST")
        private fun kids(wireframe: MutableMap<String, Any?>): MutableList<MutableMap<String, Any?>> =
            wireframe.getOrPut("children") { ArrayList<MutableMap<String, Any?>>() } as MutableList<MutableMap<String, Any?>>

        private fun copy(source: Map<*, *>): MutableMap<String, Any?> {
            val map = LinkedHashMap<String, Any?>()
            for ((key, value) in source) {
                if (key !=
                    "children"
                ) {
                    map[key.toString()] = if (value is Map<*, *>) LinkedHashMap(value) else value
                }
            }
            map["children"] = children(source).map { copy(it) }.toMutableList()
            if (byId.put(map["id"], map) != null) throw AssertionError("Wireframe ${map["id"]} is in the tree twice")
            return map
        }

        /** Makes the wireframe with the ID of [source] the same as [source], inside it too. */
        fun replace(source: Map<*, *>) {
            val target = wireframe(source["id"])
            kids(target).forEach { forget(it) }
            target.clear()
            for ((key, value) in source) {
                if (key !=
                    "children"
                ) {
                    target[key.toString()] = if (value is Map<*, *>) LinkedHashMap(value) else value
                }
            }
            target["children"] = children(source).map { copy(it) }.toMutableList()
        }

        private fun forget(wireframe: MutableMap<String, Any?>) {
            byId.remove(wireframe["id"])
            kids(wireframe).forEach { forget(it) }
        }

        fun apply(event: Event) {
            if (event.type != 3) return
            val data = event.data
            when (data["source"]) {
                0 -> {
                    for (remove in data.list("removes")) {
                        val siblings = kids(wireframe(remove["parentId"]))
                        val index = siblings.indexOfFirst { it["id"] == remove["id"] }
                        if (index < 0) throw AssertionError("Remove of ${remove["id"]}, which is not in ${remove["parentId"]}")
                        forget(siblings.removeAt(index))
                    }
                    for (add in data.list("adds")) {
                        val siblings = kids(wireframe(add["parentId"]))
                        val node = copy(add["node"] as Map<*, *>)
                        val next = add["nextId"]
                        if (next == null) {
                            siblings.add(node)
                        } else {
                            val index = siblings.indexOfFirst { it["id"] == next }
                            if (index < 0) throw AssertionError("Add of ${node["id"]} before $next, which is not in ${add["parentId"]} yet")
                            siblings.add(index, node)
                        }
                    }
                    for (text in data.list("texts")) wireframe(text["id"])["text"] = text["value"]
                    for (change in data.list("attributes")) {
                        val target = wireframe(change["id"])
                        for ((key, value) in change["attributes"] as Map<*, *>) {
                            if (key == "style") {
                                @Suppress("UNCHECKED_CAST")
                                val style = LinkedHashMap(target["style"] as? Map<Any?, Any?> ?: emptyMap())
                                for ((name, item) in value as Map<*, *>) if (item == null) style.remove(name) else style[name] = item
                                if (style.isEmpty()) target.remove("style") else target["style"] = style
                            } else if (value == null) {
                                target.remove(key)
                            } else {
                                target[key.toString()] = value
                            }
                        }
                    }
                }

                3 -> {
                    val target = wireframe(data["id"])
                    if (target.containsKey("scrollX")) target["scrollX"] = data["x"] else target["scrollY"] = data["y"]
                }

                5 -> {
                    val target = wireframe(data["id"])
                    when (target["type"]) {
                        "input" -> target["value"] = data["text"]
                        "slider" -> target["value"] = (data["text"] as String).toFloat()
                        else -> target["checked"] = data["isChecked"]
                    }
                }
            }
        }
    }

    /** The incremental events with this `source`, in order. */
    protected fun incremental(source: Int): List<Map<String, Any?>> =
        events.filter { it.type == 3 && it.data["source"] == source }.map { it.data }

    protected fun List<Map<*, *>>.tagged(tag: String): Map<*, *> = single { it["identifier"] == tag }

    /** The input of the text field [tag]: the field itself, or one inside it. */
    protected fun List<Map<*, *>>.inputIn(tag: String): Map<*, *> = flatten(tagged(tag)).single { it["type"] == "input" }

    protected fun List<Map<*, *>>.parentOf(child: Map<*, *>): Map<*, *> = single { children(it).any { c -> c === child } }

    protected fun Map<*, *>.style(): Map<*, *> = this["style"] as? Map<*, *> ?: emptyMap<Any, Any>()

    @Suppress("UNCHECKED_CAST")
    protected fun children(wireframe: Map<*, *>): List<Map<*, *>> = (wireframe["children"] as? List<Map<*, *>>).orEmpty()

    protected fun flatten(wireframe: Map<*, *>): List<Map<*, *>> = listOf(wireframe) + children(wireframe).flatMap { flatten(it) }

    /** The paths of an image's drawing, groups opened. */
    protected fun paths(image: Map<*, *>): List<Map<*, *>> {
        fun open(node: Map<*, *>): List<Map<*, *>> = if (node["type"] == "path") listOf(node) else children(node).flatMap { open(it) }
        val vector = image["vector"] as? Map<*, *> ?: return emptyList()
        return children(vector).flatMap { open(it) }
    }

    /** The groups of an image's drawing, at any depth. */
    protected fun groups(image: Map<*, *>): List<Map<*, *>> {
        fun open(node: Map<*, *>): List<Map<*, *>> =
            if (node["type"] == "group") listOf(node) + children(node).flatMap { open(it) } else emptyList()
        val vector = image["vector"] as? Map<*, *> ?: return emptyList()
        return children(vector).flatMap { open(it) }
    }
}

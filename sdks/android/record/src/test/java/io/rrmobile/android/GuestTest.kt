package io.rrmobile.android

import io.rrmobile.android.internal.NativeWireframe
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.events.GuestTree
import io.rrmobile.android.internal.events.Pipeline
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The host's copy of a guest's subtree, and what the host emits for a guest (feature spec 012). */
class GuestTest {
    private val base = 1_000_000_000L

    /** The ID of the wireframe of the Flutter view, which is the host's. */
    private val flutterView: Any = 3

    private fun node(
        id: Long,
        type: String = "view",
        vararg props: Pair<String, Any?>,
        children: List<Map<String, Any?>> = emptyList(),
    ): Map<String, Any?> {
        val map = linkedMapOf<String, Any?>("id" to id, "type" to type)
        map.putAll(props)
        if (children.isNotEmpty()) map["children"] = children
        return map
    }

    private fun mutation(
        removes: List<Map<String, Any?>> = emptyList(),
        adds: List<Map<String, Any?>> = emptyList(),
        texts: List<Map<String, Any?>> = emptyList(),
        attributes: List<Map<String, Any?>> = emptyList(),
    ): Map<String, Any?> = linkedMapOf("source" to 0, "removes" to removes, "adds" to adds, "texts" to texts, "attributes" to attributes)

    private fun screen() =
        node(
            base + 1,
            "view",
            "x" to 0,
            "y" to 0,
            "width" to 400,
            "height" to 800,
            children =
                listOf(
                    node(base + 2, "text", "text" to "Hello", "style" to mapOf("color" to "#000000", "fontSize" to 14)),
                    node(
                        base + 3,
                        "view",
                        "scrollY" to 0,
                        children = listOf(node(base + 4, "input", "value" to "", "inputType" to "text")),
                    ),
                    node(base + 5, "slider", "value" to 0.5),
                    node(base + 6, "switch", "checked" to false),
                ),
        )

    @Suppress("UNCHECKED_CAST")
    private fun children(map: Map<String, Any?>?): List<Map<String, Any?>> = map?.get("children") as? List<Map<String, Any?>> ?: emptyList()

    // The copy.

    @Test
    fun theCopyIsTheSubtreeItWasGiven() {
        val tree = GuestTree()
        assertTrue(tree.isEmpty)
        assertNull(tree.toMap())
        tree.replace(screen())
        assertEquals(screen(), tree.toMap())
        assertEquals(base + 1, tree.rootId)
        tree.replace(null)
        assertTrue(tree.isEmpty)
    }

    @Test
    fun aUiChangeIsAppliedInAReadersOrder() {
        val tree = GuestTree()
        tree.replace(screen())
        tree.apply(
            mutation(
                removes = listOf(mapOf("parentId" to base + 1, "id" to base + 5)),
                adds =
                    listOf(
                        // Added before the scrolling view, and one at the end.
                        mapOf("parentId" to base + 1, "nextId" to base + 3, "node" to node(base + 7, "text", "text" to "New")),
                        mapOf(
                            "parentId" to base + 1,
                            "nextId" to null,
                            "node" to node(base + 8, "view", children = listOf(node(base + 9, "text", "text" to "Inside"))),
                        ),
                    ),
                texts = listOf(mapOf("id" to base + 2, "value" to "Goodbye")),
                attributes =
                    listOf(
                        mapOf(
                            "id" to base + 2,
                            "attributes" to mapOf("style" to mapOf("color" to "#ff0000", "fontSize" to null), "lineBreaks" to listOf(3)),
                        ),
                        mapOf("id" to base + 4, "attributes" to mapOf("inputType" to null, "x" to 12)),
                    ),
            ),
        )
        assertFalse(tree.broken)
        val top = children(tree.toMap())
        assertEquals(listOf(base + 2, base + 7, base + 3, base + 6, base + 8), top.map { it["id"] })
        assertEquals("Goodbye", top[0]["text"])
        // Style is merged one key at a time, and a key set to null goes away.
        assertEquals(mapOf("color" to "#ff0000"), top[0]["style"])
        assertEquals(listOf(3), top[0]["lineBreaks"])
        val input = children(top[2])[0]
        assertFalse(input.containsKey("inputType"))
        assertEquals(12, input["x"])
        assertEquals("Inside", children(top[4])[0]["text"])
        // A wireframe inside one that was added can be changed afterwards.
        tree.apply(mutation(texts = listOf(mapOf("id" to base + 9, "value" to "Still inside"))))
        assertEquals("Still inside", children(children(tree.toMap())[4])[0]["text"])
    }

    @Test
    fun aMovedWireframeIsRemovedAndAddedWithTheSameId() {
        val tree = GuestTree()
        tree.replace(screen())
        tree.apply(
            mutation(
                removes = listOf(mapOf("parentId" to base + 1, "id" to base + 2)),
                adds = listOf(mapOf("parentId" to base + 3, "nextId" to base + 4, "node" to node(base + 2, "text", "text" to "Hello"))),
            ),
        )
        assertFalse(tree.broken)
        val top = children(tree.toMap())
        assertEquals(listOf(base + 3, base + 5, base + 6), top.map { it["id"] })
        assertEquals(listOf(base + 2, base + 4), children(top[0]).map { it["id"] })
    }

    @Test
    fun scrollsAndInputsChangeTheCopy() {
        val tree = GuestTree()
        tree.replace(screen())
        tree.apply(mapOf("source" to 3, "id" to base + 3, "x" to 0, "y" to 120.5))
        tree.apply(mapOf("source" to 5, "id" to base + 4, "text" to "****", "isChecked" to false))
        tree.apply(mapOf("source" to 5, "id" to base + 5, "text" to "0.75", "isChecked" to false))
        tree.apply(mapOf("source" to 5, "id" to base + 6, "text" to "", "isChecked" to true))
        // A touch changes no wireframe.
        tree.apply(mapOf("source" to 2, "type" to 7, "id" to base + 6, "x" to 1, "y" to 2))
        val top = children(tree.toMap())
        assertEquals(120.5, top[1]["scrollY"])
        // The view scrolls down only: no scrollX is made up for it.
        assertFalse(top[1].containsKey("scrollX"))
        assertEquals("****", children(top[1])[0]["value"])
        assertEquals(0.75, top[2]["value"])
        assertEquals(true, top[3]["checked"])
        assertFalse(tree.broken)
    }

    @Test
    fun aChangeToAWireframeTheCopyDoesNotHaveBreaksIt() {
        val tree = GuestTree()
        tree.replace(screen())
        tree.apply(mutation(texts = listOf(mapOf("id" to base + 99, "value" to "?"))))
        assertTrue(tree.broken)
        assertNull(tree.toMap())
        tree.replace(screen())
        assertFalse(tree.broken)
        assertEquals(screen(), tree.toMap())
    }

    // What the host emits.

    private class Recording {
        val events = ArrayList<Event>()
        val wanted = ArrayList<Any>()
        val pipeline =
            Pipeline(RecordOptions(), emptyList(), { event, _ -> events.add(event) }, { throw AssertionError(it) }).also {
                it.onTreeWanted = { guest -> wanted.add(guest) }
            }

        fun meta(toolkit: String = "views"): Map<String, Any?> =
            linkedMapOf(
                "href" to "Main",
                "width" to 400f,
                "height" to 800f,
                "rrmobile" to linkedMapOf("platform" to "android", "toolkit" to toolkit),
            )

        /** A window with the view of [guest] in it, as the tree walk reads it. */
        fun root(
            guest: Any?,
            extra: Wireframe? = null,
            natives: List<NativeWireframe>? = null,
        ): Wireframe {
            val root = Wireframe(1, Wireframe.TYPE_ROOT, 0f, 0f, 400f, 800f)
            val window = Wireframe(2, Wireframe.TYPE_VIEW, 0f, 0f, 400f, 800f)
            val flutter = Wireframe(3, if (guest != null) Wireframe.TYPE_VIEW else Wireframe.TYPE_PLACEHOLDER, 0f, 0f, 400f, 800f)
            if (guest != null) flutter.guest = guest else flutter.put("label", "flutter")
            flutter.natives = natives
            window.add(flutter)
            if (extra != null) window.add(extra)
            root.add(window)
            return root
        }

        @Suppress("UNCHECKED_CAST")
        fun flutterView(event: Event): Map<String, Any?> {
            val node = event.data["node"] as Map<String, Any?>
            val window = (node["children"] as List<Map<String, Any?>>)[0]
            return (window["children"] as List<Map<String, Any?>>)[0]
        }
    }

    @Test
    fun theFirstSnapshotHoldsTheSubtreeAGuestHandedOverBeforeIt() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screen(), "material", 10)
        // Nothing is emitted for a guest before the recording has begun.
        assertTrue(recording.events.isEmpty())
        recording.pipeline.snapshot(recording.root(guest), recording.meta(), 20, false, guestsOnly = true)
        assertEquals(listOf(4, 2), recording.events.map { it.type })
        // The screen's only native content is the Flutter view: the toolkit is the guest's alone (rule 49).
        assertEquals("material", (recording.events[0].data["rrmobile"] as Map<*, *>)["toolkit"])
        val view = recording.flutterView(recording.events[1])
        assertEquals("view", view["type"])
        assertEquals(listOf(screen()), view["children"])
    }

    @Test
    fun aSubtreeThatArrivesLaterIsAddedUnderTheGuestsView() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.snapshot(recording.root(guest), recording.meta(), 20, false)
        assertFalse(recording.flutterView(recording.events[1]).containsKey("children"))
        recording.pipeline.guestTree(guest, screen(), "cupertino", 30)
        assertEquals(3, recording.events.size)
        val data = recording.events[2].data
        assertEquals(0, data["source"])
        assertEquals(emptyList<Any?>(), data["removes"])
        assertEquals(listOf(mapOf("parentId" to flutterView, "nextId" to null, "node" to screen())), data["adds"])
        // A second whole subtree replaces the first (rule 19).
        recording.pipeline.guestTree(guest, node(base + 20, "view"), "cupertino", 40)
        val again = recording.events[3].data
        assertEquals(listOf(mapOf("parentId" to flutterView, "id" to base + 1)), again["removes"])
        assertEquals(listOf(mapOf("parentId" to flutterView, "nextId" to null, "node" to node(base + 20, "view"))), again["adds"])
    }

    @Test
    fun whatAGuestHandsOverIsEmittedAsItIsAndACheckoutHoldsIt() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screen(), "material", 10)
        recording.pipeline.snapshot(recording.root(guest), recording.meta(), 20, false, guestsOnly = true)
        val change = mutation(texts = listOf(mapOf("id" to base + 2, "value" to "Changed")))
        recording.pipeline.guestChange(guest, change, 30)
        val scroll = mapOf<String, Any?>("source" to 3, "id" to base + 3, "x" to 0, "y" to 64)
        recording.pipeline.guestChange(guest, scroll, 40)
        assertEquals(listOf(4, 2, 3, 3), recording.events.map { it.type })
        assertEquals(change, recording.events[2].data)
        assertEquals(30L, recording.events[2].timestamp)
        assertEquals(scroll, recording.events[3].data)
        // A native reading that changed nothing says nothing about the guest's wireframes.
        recording.pipeline.update(recording.root(guest), 50, "views", guestsOnly = true)
        assertEquals(4, recording.events.size)
        // A full snapshot is written from the copy: nobody asks the guest (rule 18).
        recording.pipeline.snapshot(recording.root(guest), recording.meta(), 60, true, guestsOnly = true)
        val inside = children(recording.flutterView(recording.events[5]))[0]
        assertEquals("Changed", children(inside)[0]["text"])
        assertEquals(64, children(inside)[1]["scrollY"])
        assertTrue(recording.wanted.isEmpty())
    }

    @Test
    fun aGuestThatJoinsLaterReplacesThePlaceholder() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.snapshot(recording.root(null), recording.meta(), 20, false)
        assertEquals("flutter", recording.flutterView(recording.events[1])["label"])
        // The subtree comes first, and the reading that sees the guest's view after it.
        recording.pipeline.guestTree(guest, screen(), "material", 30)
        assertEquals(2, recording.events.size)
        recording.pipeline.update(recording.root(guest), 40, "views", guestsOnly = true)
        assertEquals(3, recording.events.size)
        val data = recording.events[2].data
        assertEquals(listOf(mapOf("parentId" to 2, "id" to 3)), data["removes"])
        val added = (data["adds"] as List<*>)[0] as Map<*, *>
        val view = added["node"] as Map<*, *>
        assertEquals("view", view["type"])
        assertEquals(listOf(screen()), view["children"])
    }

    @Test
    fun anotherGuestInTheSameViewPutsItsWireframesThere() {
        val recording = Recording()
        val first = Any()
        recording.pipeline.guestTree(first, screen(), "material", 10)
        recording.pipeline.snapshot(recording.root(first), recording.meta(), 20, false, guestsOnly = true)
        // Dart started anew: the guest it had left, and a new one draws in the same view. Its subtree
        // is there before the host reads again.
        recording.pipeline.guestLeft(first, 30)
        val second = Any()
        recording.pipeline.guestTree(second, node(2 * base + 1, "view"), "material", 35)
        assertEquals(3, recording.events.size)
        recording.pipeline.update(recording.root(second), 40, "views", guestsOnly = true)
        assertEquals(4, recording.events.size)
        val view = ((recording.events[3].data["adds"] as List<*>)[0] as Map<*, *>)["node"] as Map<*, *>
        assertEquals(3, view["id"])
        assertEquals(listOf(node(2 * base + 1, "view")), view["children"])
    }

    @Test
    fun theToolkitNamesTheHostsFirstWhenNativeViewsShowSomething() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screen(), "material", 10)
        val text = Wireframe(9, Wireframe.TYPE_TEXT, 0f, 0f, 100f, 20f).also { it.text = "Native" }
        recording.pipeline.snapshot(recording.root(guest, text), recording.meta(), 20, false, guestsOnly = false)
        assertEquals("views+material", (recording.events[0].data["rrmobile"] as Map<*, *>)["toolkit"])
    }

    @Test
    fun aGuestThatLeavesTakesItsWireframesWithIt() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screen(), "material", 10)
        recording.pipeline.snapshot(recording.root(guest), recording.meta(), 20, false, guestsOnly = true)
        recording.pipeline.guestLeft(guest, 30)
        assertEquals(listOf(mapOf("parentId" to flutterView, "id" to base + 1)), recording.events[2].data["removes"])
        // What it hands over afterwards is dropped.
        recording.pipeline.guestChange(guest, mutation(texts = listOf(mapOf("id" to base + 2, "value" to "Late"))), 40)
        assertEquals(3, recording.events.size)
        // The next reading has the placeholder in the view's place.
        recording.pipeline.update(recording.root(null), 50, "views")
        val data = recording.events[3].data
        assertEquals(listOf(mapOf("parentId" to 2, "id" to 3)), data["removes"])
        assertEquals("placeholder", (((data["adds"] as List<*>)[0] as Map<*, *>)["node"] as Map<*, *>)["type"])
    }

    @Test
    fun aChangeTheCopyCannotTakeAsksTheGuestForItsSubtreeAgain() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screen(), "material", 10)
        recording.pipeline.snapshot(recording.root(guest), recording.meta(), 20, false, guestsOnly = true)
        recording.pipeline.guestChange(guest, mutation(texts = listOf(mapOf("id" to base + 99, "value" to "?"))), 30)
        assertEquals(listOf<Any>(guest), recording.wanted)
        // What was emitted for the guest is taken out, and the change itself is not emitted.
        assertEquals(3, recording.events.size)
        assertEquals(listOf(mapOf("parentId" to flutterView, "id" to base + 1)), recording.events[2].data["removes"])
        recording.pipeline.guestTree(guest, screen(), "material", 40)
        assertEquals(emptyList<Any?>(), recording.events[3].data["removes"])
        assertEquals(1, (recording.events[3].data["adds"] as List<*>).size)
    }

    // Native views inside what a guest shows (rules 31 to 36).

    /** A screen of the guest's with a wireframe for a native view, which is empty: the host fills it. */
    private fun screenWithNative() =
        node(
            base + 1,
            "view",
            "x" to 0,
            "y" to 0,
            "width" to 400,
            "height" to 800,
            children =
                listOf(
                    node(base + 2, "text", "text" to "Above"),
                    node(base + 3, "view", "x" to 0, "y" to 100, "width" to 400, "height" to 200),
                    node(base + 4, "text", "text" to "Over the native view"),
                ),
        )

    /** A native view as the host read it: a view with one text. */
    private fun native(
        label: String,
        id: Int = 10,
        scrollY: Float? = null,
    ): NativeWireframe {
        val view = Wireframe(id, Wireframe.TYPE_VIEW, 0f, 0f, 400f, 200f)
        if (scrollY != null) view.put("scrollY", scrollY)
        val text = Wireframe(id + 1, Wireframe.TYPE_TEXT, 8f, 8f, 100f, 20f)
        text.text = label
        view.add(text)
        return NativeWireframe(base + 3, view)
    }

    private fun adds(event: Event): List<Map<*, *>> = (event.data["adds"] as List<*>).map { it as Map<*, *> }

    @Test
    fun aNativeViewIsInsideTheGuestsWireframeInASnapshot() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screenWithNative(), "material", 10)
        recording.pipeline.snapshot(recording.root(guest, natives = listOf(native("Native"))), recording.meta(), 20, false)
        assertEquals(listOf(4, 2), recording.events.map { it.type })
        val screen = children(recording.flutterView(recording.events[1]))[0]
        // Between the guest's own wireframes, where the guest put it (rule 34).
        assertEquals(listOf<Any>(base + 2, base + 3, base + 4), children(screen).map { it["id"] })
        val inside = children(children(screen)[1])
        assertEquals(listOf<Any>(10), inside.map { it["id"] })
        assertEquals("Native", children(inside[0])[0]["text"])
        // The same reading again says nothing.
        recording.pipeline.update(recording.root(guest, natives = listOf(native("Native"))), 30, "views")
        assertEquals(2, recording.events.size)
    }

    @Test
    fun aNativeViewThatIsNamedLaterIsAddedAndWhatChangesInsideItIsAUiChange() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screenWithNative(), "material", 10)
        recording.pipeline.snapshot(recording.root(guest), recording.meta(), 20, false)
        recording.pipeline.update(recording.root(guest, natives = listOf(native("Native"))), 30, "views")
        assertEquals(3, recording.events.size)
        val added = adds(recording.events[2]).single()
        assertEquals(base + 3, added["parentId"])
        assertNull(added["nextId"])
        assertEquals(10, (added["node"] as Map<*, *>)["id"])
        // A text inside it changes: the host's IDs, in the host's own event.
        recording.pipeline.update(recording.root(guest, natives = listOf(native("Changed"))), 40, "views")
        assertEquals(listOf(mapOf("id" to 11, "value" to "Changed")), recording.events[3].data["texts"])
        // It scrolls.
        recording.pipeline.update(recording.root(guest, natives = listOf(native("Changed", scrollY = 0f))), 50, "views")
        recording.pipeline.update(recording.root(guest, natives = listOf(native("Changed", scrollY = 40f))), 60, "views")
        val scroll = recording.events.last().data
        assertEquals(3, scroll["source"])
        assertEquals(10, scroll["id"])
        // A checkout holds the native view as it is now, from the copy.
        recording.pipeline.snapshot(recording.root(guest, natives = listOf(native("Changed", scrollY = 40f))), recording.meta(), 70, true)
        val screen = children(recording.flutterView(recording.events.last()))[0]
        val view = children(children(screen)[1])[0]
        assertEquals("Changed", children(view)[0]["text"])
        assertEquals(40f, (view["scrollY"] as Number).toFloat())
        // No longer named: it is taken out.
        val before = recording.events.size
        recording.pipeline.update(recording.root(guest), 80, "views")
        assertEquals(before + 1, recording.events.size)
        assertEquals(listOf(mapOf<String, Any?>("parentId" to base + 3, "id" to 10)), recording.events.last().data["removes"])
        assertTrue(recording.wanted.isEmpty())
    }

    @Test
    fun aNativeViewFollowsTheWireframeTheGuestTakesOutAndPutsBack() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screenWithNative(), "material", 10)
        recording.pipeline.snapshot(recording.root(guest, natives = listOf(native("Native"))), recording.meta(), 20, false)
        // The guest takes the wireframe out: the native view inside it goes with it, and nothing more is said.
        recording.pipeline.guestChange(guest, mutation(removes = listOf(mapOf("parentId" to base + 1, "id" to base + 3))), 30)
        assertEquals(3, recording.events.size)
        // A reading in between finds the native view still, with no wireframe to put it in.
        recording.pipeline.update(recording.root(guest, natives = listOf(native("Native"))), 35, "views")
        assertEquals(3, recording.events.size)
        // The guest puts it back, empty: the host adds the native view again.
        val back =
            mutation(
                adds =
                    listOf(
                        mapOf(
                            "parentId" to base + 1,
                            "nextId" to base + 4,
                            "node" to node(base + 3, "view", "width" to 400, "height" to 200),
                        ),
                    ),
            )
        recording.pipeline.guestChange(guest, back, 40)
        assertEquals(5, recording.events.size)
        assertEquals(back, recording.events[3].data)
        val added = adds(recording.events[4]).single()
        assertEquals(base + 3, added["parentId"])
        assertEquals(10, (added["node"] as Map<*, *>)["id"])
        // A change of the guest's that does not touch it says nothing about the native view.
        recording.pipeline.guestChange(guest, mutation(texts = listOf(mapOf("id" to base + 2, "value" to "Still above"))), 50)
        assertEquals(6, recording.events.size)
        assertTrue(recording.wanted.isEmpty())
    }

    @Test
    fun aWholeNewSubtreeOfTheGuestsHoldsItsNativeViews() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, screenWithNative(), "material", 10)
        recording.pipeline.snapshot(recording.root(guest, natives = listOf(native("Native"))), recording.meta(), 20, false)
        recording.pipeline.guestTree(guest, screenWithNative(), "material", 30)
        val added = adds(recording.events[2]).single()
        val screen = added["node"] as Map<String, Any?>
        assertEquals("Native", children(children(children(screen)[1])[0])[0]["text"])
        // And nothing is added a second time by the next reading.
        recording.pipeline.update(recording.root(guest, natives = listOf(native("Native"))), 40, "views")
        assertEquals(3, recording.events.size)
    }

    @Test
    fun aNativeViewWithNoWireframeOfTheGuestsIsNotRecorded() {
        val recording = Recording()
        val guest = Any()
        recording.pipeline.guestTree(guest, node(base + 20, "view"), "material", 10)
        recording.pipeline.snapshot(recording.root(guest, natives = listOf(native("Native"))), recording.meta(), 20, false)
        assertFalse(
            recording.events[1]
                .data
                .toString()
                .contains("Native"),
        )
        recording.pipeline.update(recording.root(guest, natives = listOf(native("Other"))), 30, "views")
        assertEquals(2, recording.events.size)
        assertTrue(recording.wanted.isEmpty())
    }
}

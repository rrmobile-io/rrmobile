package io.rrmobile.android

import io.rrmobile.android.internal.Node
import io.rrmobile.android.internal.events.Differ
import io.rrmobile.android.internal.events.Ignored
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** The difference between two wireframe trees: specs/format/events.md, "UI change". */
class DifferTest {
    private fun node(
        id: Int,
        type: String = "view",
        vararg props: Pair<String, Any?>,
        children: List<Node> = emptyList(),
        ignored: Boolean = false,
        focused: Boolean = false,
    ) = Node(id, type, linkedMapOf(*props), children, ignored, focused)

    private fun root(vararg children: Node) = node(1, "root", children = children.toList())

    @Test
    fun nothingChanged() {
        val tree = root(node(2, children = listOf(node(3, "text", "text" to "a"))))
        val same = root(node(2, children = listOf(node(3, "text", "text" to "a"))))
        val changes = Differ.diff(tree, same)
        assertFalse(changes.hasMutation)
        assertTrue(changes.inputs.isEmpty() && changes.scrolls.isEmpty() && changes.focused.isEmpty() && changes.blurred.isEmpty())
    }

    @Test
    fun addedWithChildrenAndRemovedAtTheTop() {
        val old = root(node(2, children = listOf(node(3), node(4, children = listOf(node(5))))))
        val new = root(node(2, children = listOf(node(3), node(6, children = listOf(node(7, "text", "text" to "new"))))))
        val changes = Differ.diff(old, new)
        // Removing a wireframe removes what is inside it: 5 is not listed.
        assertEquals(listOf(mapOf("parentId" to 2, "id" to 4)), changes.removes)
        assertEquals(1, changes.adds.size)
        val add = changes.adds[0]
        assertEquals(2, add["parentId"])
        assertEquals(null, add["nextId"])
        val added = add["node"] as Map<*, *>
        assertEquals(6, added["id"])
        assertEquals("new", ((added["children"] as List<*>)[0] as Map<*, *>)["text"])
    }

    @Test
    fun nextIdIsTheSiblingDrawnAboveAndIsAlreadyThere() {
        val old = root(node(2, children = listOf(node(3), node(6))))
        val new = root(node(2, children = listOf(node(3), node(4), node(5), node(6))))
        val changes = Differ.diff(old, new)
        // 5 is added before 4, so the sibling 4 names exists when 4 is added.
        assertEquals(listOf(5 to 6, 4 to 5), changes.adds.map { (it["node"] as Map<*, *>)["id"] to it["nextId"] })
        assertTrue(changes.removes.isEmpty())
    }

    @Test
    fun attributesTextAndStyle() {
        val old =
            root(
                node(2, "view", "x" to 0f, "y" to 10f, "style" to mapOf("opacity" to 0.5f, "clip" to true, "backgroundColor" to "#ff0000")),
                node(3, "text", "text" to "Total: 1", "lineBreaks" to listOf(3), "masked" to true),
                node(4, "progress", "value" to 0.2f),
            )
        val new =
            root(
                node(2, "view", "x" to 0f, "y" to 20f, "style" to mapOf("opacity" to 0.8f, "backgroundColor" to "#ff0000")),
                node(3, "text", "text" to "Total: 2"),
                node(4, "progress"),
            )
        val changes = Differ.diff(old, new)
        assertEquals(listOf(mapOf("id" to 3, "value" to "Total: 2")), changes.texts)
        val attributes = changes.attributes.associate { it["id"] to it["attributes"] }
        // Only what changed. Style is merged key by key, and null removes.
        assertEquals(mapOf("y" to 20f, "style" to mapOf("opacity" to 0.8f, "clip" to null)), attributes[2])
        assertEquals(mapOf("lineBreaks" to null, "masked" to null), attributes[3])
        // A progress value is a UI change, not an input.
        assertEquals(mapOf("value" to null), attributes[4])
        assertTrue(changes.inputs.isEmpty())
        assertTrue(changes.adds.isEmpty() && changes.removes.isEmpty())
    }

    @Test
    fun aTextThatGoesBackToOneLineGetsAnEmptyListOfLineBreaks() {
        val old = root(node(3, "text", "text" to "Two lines", "lineBreaks" to listOf(4)))
        val new = root(node(3, "text", "text" to "Two lines", "lineBreaks" to emptyList<Int>()))
        val changes = Differ.diff(old, new)
        assertEquals(listOf(mapOf("id" to 3, "attributes" to mapOf("lineBreaks" to emptyList<Int>()))), changes.attributes)
        // An empty list and no list are not the same: the second says the lines are not known.
        val unknown = Differ.diff(new, root(node(3, "text", "text" to "Two lines")))
        assertEquals(listOf(mapOf("id" to 3, "attributes" to mapOf("lineBreaks" to null))), unknown.attributes)
        assertTrue(Differ.diff(new, root(node(3, "text", "text" to "Two lines", "lineBreaks" to emptyList<Int>()))).attributes.isEmpty())
    }

    @Test
    fun inputsControlsAndScrolling() {
        val old =
            root(
                node(2, "input", "value" to "**"),
                node(3, "input", "value" to "a", ignored = true),
                node(4, "checkbox", "checked" to false),
                node(5, "slider", "value" to 1f, "min" to 0f),
                node(6, "view", "scrollY" to 0f),
                node(7, "view", "scrollX" to 5f),
            )
        val new =
            root(
                node(2, "input", "value" to "***"),
                node(3, "input", "value" to "ab", ignored = true),
                node(4, "checkbox", "checked" to true),
                node(5, "slider", "value" to 2.5f, "min" to 0f),
                node(6, "view", "scrollY" to 48f),
                node(7, "view", "scrollX" to 5f),
            )
        val changes = Differ.diff(old, new)
        assertFalse(changes.hasMutation)
        // The ignored input says nothing.
        assertEquals(
            listOf(Triple(2, "***", false), Triple(4, "", true), Triple(5, "2.5", false)),
            changes.inputs.sortedBy { it.id }.map { Triple(it.id, it.text, it.isChecked) },
        )
        assertEquals(listOf(Triple(6, 0f, 48f)), changes.scrolls.map { Triple(it.id, it.x, it.y) })
    }

    @Test
    fun aViewThatBecomesAScrollingWireframeIsAChangeToTheView() {
        // An Android view is a scrolling wireframe from the first time it scrolls (feature spec 007, rule 31).
        val before = root(node(2, "view"), node(3, "view", "scrollY" to 4f))
        val after = root(node(2, "view", "scrollY" to 12f), node(3, "view"))
        val changes = Differ.diff(before, after)
        assertTrue(changes.scrolls.isEmpty())
        assertEquals(
            listOf(
                mapOf("id" to 2, "attributes" to mapOf("scrollY" to 12f)),
                mapOf("id" to 3, "attributes" to mapOf("scrollY" to null)),
            ),
            changes.attributes.sortedBy { it["id"] as Int },
        )
        // From then on, moving its content is a scroll.
        val scrolled = Differ.diff(after, root(node(2, "view", "scrollY" to 30f), node(3, "view")))
        assertFalse(scrolled.hasMutation)
        assertEquals(listOf(Triple(2, 0f, 30f)), scrolled.scrolls.map { Triple(it.id, it.x, it.y) })
    }

    @Test
    fun aMoveToAnotherParentIsARemoveAndAnAddWithTheSameId() {
        val old = root(node(2, children = listOf(node(4, "text", "text" to "x"))), node(3))
        val new = root(node(2), node(3, children = listOf(node(4, "text", "text" to "x"))))
        val changes = Differ.diff(old, new)
        assertEquals(listOf(mapOf("parentId" to 2, "id" to 4)), changes.removes)
        assertEquals(listOf(3 to 4), changes.adds.map { it["parentId"] to (it["node"] as Map<*, *>)["id"] })
    }

    @Test
    fun aNewOrderReAddsOnlyWhatMoved() {
        val old = root(node(2, children = listOf(node(3), node(4), node(5), node(6))))
        val new = root(node(2, children = listOf(node(4), node(5), node(6), node(3))))
        val changes = Differ.diff(old, new)
        assertEquals(listOf(mapOf("parentId" to 2, "id" to 3)), changes.removes)
        assertEquals(listOf(3 to null), changes.adds.map { (it["node"] as Map<*, *>)["id"] to it["nextId"] })
    }

    @Test
    fun aNewTypeIsARemoveAndAnAdd() {
        val old = root(node(2, "view"))
        val new = root(node(2, "placeholder", "label" to "blocked"))
        val changes = Differ.diff(old, new)
        assertEquals(listOf(mapOf("parentId" to 1, "id" to 2)), changes.removes)
        assertEquals("placeholder", (changes.adds.single()["node"] as Map<*, *>)["type"])
        assertTrue(changes.attributes.isEmpty())
    }

    @Test
    fun focusMovesFromOneInputToAnother() {
        val old =
            root(
                node(2, "input", "value" to "", focused = true),
                node(3, "input", "value" to ""),
                node(4, "input", "value" to "", focused = true),
            )
        val new = root(node(2, "input", "value" to ""), node(3, "input", "value" to "", focused = true))
        val changes = Differ.diff(old, new)
        assertEquals(listOf(3), changes.focused)
        // 4 lost focus by leaving; the pipeline does not emit a blur for a wireframe that is gone.
        assertEquals(setOf(2, 4), changes.blurred.toSet())
        assertEquals(setOf(1, 2, 3), changes.ids)
    }

    @Test
    fun anIgnoredInputKeepsWhatItWasRecordedWith() {
        // Its value, its look and what is inside it stay; only its place and size follow the view
        // (specs/api/privacy.md, "Ignore").
        val old =
            root(
                node(
                    2,
                    "slider",
                    "x" to 0f,
                    "y" to 0f,
                    "width" to 100f,
                    "height" to 20f,
                    "value" to 1f,
                    children = listOf(node(3, "image", "vector" to "thumb at 1")),
                    ignored = true,
                ),
                node(4, "slider", "x" to 0f, "y" to 30f, "value" to 1f, children = listOf(node(5, "image", "vector" to "thumb at 1"))),
            )
        val new =
            root(
                node(
                    2,
                    "slider",
                    "x" to 0f,
                    "y" to 8f,
                    "width" to 100f,
                    "height" to 20f,
                    "value" to 9f,
                    children = listOf(node(3, "image", "vector" to "thumb at 9")),
                    ignored = true,
                ),
                node(4, "slider", "x" to 0f, "y" to 30f, "value" to 9f, children = listOf(node(5, "image", "vector" to "thumb at 9"))),
            )
        val kept = Ignored.freeze(old, new)
        val changes = Differ.diff(old, kept)
        assertEquals(
            listOf(
                mapOf("id" to 5, "attributes" to mapOf("vector" to "thumb at 9")),
                mapOf("id" to 2, "attributes" to mapOf("y" to 8f)),
            ),
            changes.attributes,
        )
        assertEquals(listOf(4), changes.inputs.map { it.id })
        // The tree the next change is measured from is what the replay shows.
        assertEquals(1f, kept.children[0].props["value"])
        assertEquals("thumb at 1", kept.children[0].children[0].props["vector"])
    }

    @Test
    fun anIgnoredInputTakesTheFocusOfWhatIsInsideIt() {
        val old = root(node(2, children = listOf(node(3, "input", "value" to "a")), ignored = true))
        val new = root(node(2, children = listOf(node(3, "input", "value" to "ab", focused = true)), ignored = true))
        val kept = Ignored.freeze(old, new)
        val changes = Differ.diff(old, kept)
        assertFalse(changes.hasMutation)
        assertTrue(changes.inputs.isEmpty())
        assertEquals(listOf(3), changes.focused)
    }

    @Test
    fun anInputIsKeptOnlyWhileItIsIgnoredAndOfTheSameType() {
        val old = root(node(2, "checkbox", "checked" to false, ignored = true), node(3, "checkbox", "checked" to false, ignored = true))
        // The marker came off one; the other is now something else.
        val new = root(node(2, "checkbox", "checked" to true), node(3, "view", ignored = true))
        val kept = Ignored.freeze(old, new)
        assertEquals(true, kept.children[0].props["checked"])
        assertEquals("view", kept.children[1].type)
    }

    @Test
    fun aPartThatMovedOutOfAnIgnoredInputIsNotKeptTwice() {
        val old = root(node(2, children = listOf(node(3, "text"), node(4, "text")), ignored = true))
        val new = root(node(2, children = listOf(node(3, "text")), ignored = true), node(4, "text"))
        val kept = Ignored.freeze(old, new)
        assertEquals(listOf(3), kept.children[0].children.map { it.id })
        assertEquals(4, kept.children[1].id)
    }
}

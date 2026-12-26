package io.rrmobile.kmp

import io.rrmobile.kmp.internal.Differ
import io.rrmobile.kmp.internal.Inherited
import io.rrmobile.kmp.internal.Marker
import io.rrmobile.kmp.internal.Privacy
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

@OptIn(RRMobileInternalApi::class)
class CoreTest {
    private fun node(
        id: Int,
        type: String = "view",
        vararg children: Wireframe,
        build: Wireframe.() -> Unit = {},
    ): Wireframe =
        Wireframe(id, type).apply {
            width = 10.0
            height = 10.0
            this.children.addAll(children)
            build()
        }

    @Test
    fun anEventIsOneJsonObject() {
        val event =
            Event(5, linkedMapOf("tag" to "a\"b", "payload" to linkedMapOf("n" to 3, "half" to 0.5, "list" to listOf(true, null))), 12L)
        assertEquals("""{"type":5,"data":{"tag":"a\"b","payload":{"n":3,"half":0.5,"list":[true,null]}},"timestamp":12}""", event.toJson())
    }

    @Test
    fun aWholeNumberIsWrittenWithNoFraction() {
        assertEquals("""{"type":3,"data":{"x":16},"timestamp":1}""", Event(3, mapOf("x" to 16.0), 1L).toJson())
    }

    // specs/format/events.md, "UI change"
    @Test
    fun aReadingThatChangedNothingAddsNothing() {
        val changes = Differ.diff(node(1, "root", node(2), node(3)), node(1, "root", node(2), node(3)))
        assertFalse(changes.hasUiChange)
    }

    @Test
    fun aViewThatArrivedIsAddedWithEverythingInsideIt() {
        val changes = Differ.diff(node(1, "root", node(2)), node(1, "root", node(2), node(3, "view", node(4, "text"))))
        assertEquals(1, changes.adds.size)
        val add = changes.adds.single()
        assertEquals(1, add["parentId"])
        assertEquals(null, add["nextId"])
        @Suppress("UNCHECKED_CAST")
        val added = add["node"] as Map<String, Any?>
        assertEquals(3, added["id"])
        assertEquals(1, (added["children"] as List<*>).size)
        assertTrue(changes.removes.isEmpty())
    }

    @Test
    fun anAddNamesTheSiblingDrawnAboveIt() {
        val changes = Differ.diff(node(1, "root", node(3)), node(1, "root", node(2), node(3)))
        assertEquals(3, changes.adds.single()["nextId"])
    }

    @Test
    fun aViewThatLeftIsRemovedOnceWithItsParent() {
        val changes = Differ.diff(node(1, "root", node(2, "view", node(3))), node(1, "root"))
        assertEquals<List<Map<String, Any?>>>(listOf(mapOf("parentId" to 1, "id" to 2)), changes.removes)
    }

    @Test
    fun aViewThatChangedItsPlaceAmongItsSiblingsIsRemovedAndAdded() {
        val changes = Differ.diff(node(1, "root", node(2), node(3), node(4)), node(1, "root", node(4), node(2), node(3)))
        assertEquals(listOf(4), changes.removes.map { it["id"] })
        assertEquals(listOf(4), changes.adds.map { (it["node"] as Map<*, *>)["id"] })
        assertEquals(2, changes.adds.single()["nextId"])
    }

    @Test
    fun aChangedTextIsATextChange() {
        val changes =
            Differ.diff(
                node(1, "root", node(2, "text") { props["text"] = "Total: 1" }),
                node(1, "root", node(2, "text") { props["text"] = "Total: 2" }),
            )
        assertEquals<List<Map<String, Any?>>>(listOf(mapOf("id" to 2, "value" to "Total: 2")), changes.texts)
        assertTrue(changes.attributes.isEmpty())
    }

    @Test
    fun aStyleKeyThatWentIsSetToNull() {
        val changes =
            Differ.diff(
                node(
                    1,
                    "root",
                    node(2) {
                        style["opacity"] = 0.5
                        style["backgroundColor"] = "#ff0000"
                    },
                ),
                node(
                    1,
                    "root",
                    node(2) {
                        style["backgroundColor"] = "#ff0000"
                        y = 4.0
                    },
                ),
            )
        val attributes = changes.attributes.single()["attributes"] as Map<*, *>
        assertEquals(4.0, attributes["y"])
        assertEquals(mapOf("opacity" to null), attributes["style"])
    }

    @Test
    fun aValueIsAnInputEventAndAScrollPositionAScrollEvent() {
        val changes =
            Differ.diff(
                node(
                    1,
                    "root",
                    node(2, "input") { props["value"] = "*" },
                    node(3, "switch") { props["checked"] = false },
                    node(4) { props["scrollY"] = 0.0 },
                ),
                node(
                    1,
                    "root",
                    node(2, "input") { props["value"] = "**" },
                    node(3, "switch") { props["checked"] = true },
                    node(4) { props["scrollY"] = 40.0 },
                ),
            )
        assertFalse(changes.hasUiChange)
        assertEquals<List<Map<String, Any?>>>(
            listOf(mapOf("id" to 2, "text" to "**", "isChecked" to false), mapOf("id" to 3, "text" to "", "isChecked" to true)),
            changes.inputs,
        )
        assertEquals<List<Map<String, Any?>>>(listOf(mapOf("id" to 4, "x" to 0, "y" to 40.0)), changes.scrolls)
    }

    // specs/api/privacy.md, "Words of an identifier"
    @Test
    fun anIdentifierIsSplitIntoWords() {
        assertTrue("card" in Privacy.words("card_number"))
        assertTrue("card" in Privacy.words("cardNumber"))
        assertEquals(listOf("card", "number", "2"), Privacy.words("card-number-2"))
        assertFalse("card" in Privacy.words("discard_button"))
        assertFalse("pin" in Privacy.words("shopping_cart"))
    }

    // specs/api/privacy.md, "Which control wins"
    @Test
    fun aTextIsMaskedByKeywordPatternMarkerAndSelector() {
        val privacy = Privacy(RecordOptions { maskTextSelector = listOf("secret_note") })
        assertEquals("Hello there" to false, privacy.text("Hello there", emptySet(), null, false, Inherited.None))
        assertEquals("**** *****" to true, privacy.text("4.50 total", emptySet(), "account_balance", false, Inherited.None))
        assertEquals("***** ** *************" to true, privacy.text("Write to a@example.org", emptySet(), null, false, Inherited.None))
        assertEquals("*****" to true, privacy.text("Hello", setOf(Marker.Mask), null, false, Inherited.None))
        assertEquals("*****" to true, privacy.text("Hello", emptySet(), "secret_note", false, Inherited.None))
        assertEquals("*****" to true, privacy.text("Hello", emptySet(), null, false, Inherited.Mask))
        assertEquals("a@example.org" to false, privacy.text("a@example.org", setOf(Marker.Unmask), null, false, Inherited.Mask))
        assertEquals("*****" to true, privacy.text("Hello", emptySet(), null, true, Inherited.Unmask))
    }

    @Test
    fun aMaskFunctionThatFailsLeavesNothingUnmasked() {
        val errors = ArrayList<Throwable>()
        val privacy = Privacy(RecordOptions { maskTextFn = { _, _ -> throw IllegalStateException("broken") } })
        privacy.onError = { errors.add(it) }
        // The app's own mask function failed: the built-in mask is used, and the text does not leave as it is.
        assertEquals("*****" to true, privacy.text("Hello", setOf(Marker.Mask), null, false, Inherited.None))
        assertEquals(1, errors.size)
    }

    @Test
    fun anInputIsMaskedUnlessUnmaskedAndAPasswordAlways() {
        val privacy = Privacy(RecordOptions())
        assertEquals("****" to true, privacy.input("Lyon", InputKind.Text, false, emptySet(), null, false, Inherited.None))
        assertEquals("Lyon" to false, privacy.input("Lyon", InputKind.Text, false, emptySet(), null, false, Inherited.Unmask))
        assertEquals("***" to true, privacy.input("abc", InputKind.Text, true, emptySet(), null, false, Inherited.Unmask))
        assertEquals("abc" to false, privacy.input("abc", InputKind.Text, true, setOf(Marker.Unmask), null, false, Inherited.None))
        val open =
            Privacy(
                RecordOptions {
                    maskAllInputs = false
                    maskInputOptions = mapOf(InputKind.Email to true)
                },
            )
        assertEquals("Lyon" to false, open.input("Lyon", InputKind.Text, false, emptySet(), null, false, Inherited.None))
        assertEquals("***" to true, open.input("a@b", InputKind.Email, false, emptySet(), null, false, Inherited.None))
    }

    @Test
    fun aBlockSelectorMatchesWholeStringsAndExpressions() {
        val privacy = Privacy(RecordOptions { blockSelector = listOf("map", Regex("^ad_")) })
        assertTrue(privacy.isBlocked(emptySet(), "map"))
        assertFalse(privacy.isBlocked(emptySet(), "map_title"))
        assertTrue(privacy.isBlocked(emptySet(), "ad_banner"))
        assertFalse(privacy.isBlocked(emptySet(), null))
        assertTrue(privacy.isBlocked(setOf(Marker.Block), null))
    }
}

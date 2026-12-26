package io.rrmobile.kmp

import io.rrmobile.kmp.internal.Differ
import io.rrmobile.kmp.internal.Inherited
import io.rrmobile.kmp.internal.Privacy
import io.rrmobile.kmp.internal.Wireframe
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** The address of a network image (specs/api/privacy.md, "Image URLs"), and what a text's details need of the recorder. */
@OptIn(RRMobileInternalApi::class)
class ImageUrlTest {
    @Test
    fun onlyAnHttpOrHttpsAddressWithAHostIsANetworkAddress() {
        assertTrue(Privacy.isNetworkAddress("https://cdn.example.com/a.png"))
        assertTrue(Privacy.isNetworkAddress("HTTP://example.com"))
        assertFalse(Privacy.isNetworkAddress("data:image/png;base64,AAAA"))
        assertFalse(Privacy.isNetworkAddress("file:///tmp/a.png"))
        assertFalse(Privacy.isNetworkAddress("https://"))
        assertFalse(Privacy.isNetworkAddress("https:///a.png"))
        assertFalse(Privacy.isNetworkAddress("cdn.example.com/a.png"))
    }

    @Test
    fun withNoFunctionTheAddressIsRecordedInFull() {
        assertEquals(
            "https://cdn.example.com/a.png?token=1",
            Privacy(RecordOptions()).imageUrl("https://cdn.example.com/a.png?token=1", null),
        )
    }

    @Test
    fun theFunctionIsToldOfAnImageAndWhatItReturnsIsRecorded() {
        val seen = ArrayList<ViewInfo>()
        val privacy =
            Privacy(
                RecordOptions {
                    transformImageUrlFn = { url, view ->
                        seen.add(view)
                        url.substringBefore('?')
                    }
                },
            )
        assertEquals("https://cdn.example.com/a.png", privacy.imageUrl("https://cdn.example.com/a.png?token=1", "photo"))
        assertEquals(ViewKind.Image, seen.single().kind)
        assertEquals("photo", seen.single().identifier)
    }

    @Test
    fun anAddressKeptBackThrownOverOrNoNetworkAddressIsNone() {
        val errors = ArrayList<Throwable>()
        assertNull(Privacy(RecordOptions { transformImageUrlFn = { _, _ -> null } }).imageUrl("https://example.com/a.png", null))
        assertNull(
            Privacy(
                RecordOptions {
                    transformImageUrlFn = {
                        _,
                        _,
                        ->
                        "data:image/png;base64,AAAA"
                    }
                },
            ).imageUrl("https://example.com/a.png", null),
        )
        val throwing = Privacy(RecordOptions { transformImageUrlFn = { _, _ -> error("no") } })
        throwing.onError = { errors.add(it) }
        assertNull(throwing.imageUrl("https://example.com/a.png", null))
        assertEquals(1, errors.size)
    }

    @Test
    fun aPatternIsMatchedAgainstTheWholeOfATextThatWasCutShort() {
        val privacy = Privacy(RecordOptions { maskTextPatterns = listOf(Regex("4111")) })
        val (shown, masked) = privacy.text("Card 41…", emptySet(), null, false, Inherited.None, whole = "Card 4111 1111")
        assertTrue(masked)
        assertEquals("**** ***", shown)
        assertFalse(privacy.text("Card 41…", emptySet(), null, false, Inherited.None).second)
    }

    @Test
    fun anInlineBoxThatChangedSendsTheWholeInlineAgain() {
        fun text(color: String): Wireframe =
            Wireframe(2, "text").apply {
                width = 10.0
                height = 10.0
                props["text"] = "a ￼ b"
                props["spans"] = listOf(mapOf("start" to 0, "end" to 1, "style" to mapOf("fontWeight" to 700)))
                props["inline"] =
                    listOf(
                        mapOf(
                            "offset" to 2,
                            "width" to 4.0,
                            "height" to 4.0,
                            "children" to listOf(mapOf("id" to 3, "type" to "view", "style" to mapOf("backgroundColor" to color))),
                        ),
                    )
            }

        fun root(color: String): Wireframe = Wireframe(1, "root").apply { children.add(text(color)) }
        assertFalse(Differ.diff(root("#ff0000"), root("#ff0000")).hasUiChange)
        val changes = Differ.diff(root("#ff0000"), root("#00ff00"))
        assertTrue(changes.adds.isEmpty() && changes.removes.isEmpty())
        val attributes = changes.attributes.single()["attributes"] as Map<*, *>
        assertEquals(setOf<Any?>("inline"), attributes.keys)
        val box = (attributes["inline"] as List<*>).single() as Map<*, *>
        assertEquals("#00ff00", (((box["children"] as List<*>).single() as Map<*, *>)["style"] as Map<*, *>)["backgroundColor"])
    }
}

package io.rrmobile.android

import com.facebook.react.views.text.NoPreparedLayout
import com.facebook.react.views.text.PreparedLayout
import com.facebook.react.views.text.ShrunkTextView
import io.rrmobile.android.internal.react.PreparedAccess
import io.rrmobile.android.internal.react.ReactNativeViews
import io.rrmobile.android.internal.text.SharedSpanStyle
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The parts of reading React Native's views that need no device (feature spec 010). */
class ReactNativeLogicTest {
    private fun span(
        start: Int,
        end: Int,
        vararg style: Pair<String, Any?>,
        link: Boolean = false,
    ): Map<String, Any?> {
        val map = linkedMapOf<String, Any?>("start" to start, "end" to end)
        if (style.isNotEmpty()) map["style"] = linkedMapOf(*style)
        if (link) map["link"] = true
        return map
    }

    @Test
    fun whatEveryLetterSharesIsTheTextsStyle() {
        // Feature spec 010, rule 5: React Native colors every piece of a text in a span of its own.
        val style = linkedMapOf<String, Any?>("fontSize" to 16f)
        val spans =
            SharedSpanStyle.hoist(
                listOf(
                    span(0, 6, "color" to "#336699"),
                    span(6, 10, "color" to "#336699", "fontWeight" to 700),
                    span(10, 16, "color" to "#336699"),
                ),
                16,
                style,
            )
        assertEquals("#336699", style["color"])
        assertEquals(listOf(span(6, 10, "fontWeight" to 700)), spans)
    }

    @Test
    fun aGapKeepsTheSpans() {
        // Letters with no span have the text's own style: nothing is shared by all of them.
        val style = linkedMapOf<String, Any?>()
        val spans = listOf(span(0, 6, "color" to "#336699"), span(10, 16, "color" to "#336699"))
        assertEquals(spans, SharedSpanStyle.hoist(spans, 16, style))
        assertTrue(style.isEmpty())
        // Nor when the spans stop before the end.
        assertEquals(spans.take(1), SharedSpanStyle.hoist(spans.take(1), 16, style))
        assertTrue(style.isEmpty())
    }

    @Test
    fun aBackgroundAndALinkStayInTheSpans() {
        val style = linkedMapOf<String, Any?>()
        val spans =
            SharedSpanStyle.hoist(
                listOf(
                    span(0, 4, "color" to "#ff0000", "backgroundColor" to "#ffff00"),
                    span(4, 8, "color" to "#ff0000", "backgroundColor" to "#ffff00", link = true),
                ),
                8,
                style,
            )
        assertEquals(mapOf("color" to "#ff0000"), style)
        assertEquals(listOf(span(0, 4, "backgroundColor" to "#ffff00"), span(4, 8, "backgroundColor" to "#ffff00", link = true)), spans)
        // A span left with nothing is dropped, and a text left with none has none.
        val alone = linkedMapOf<String, Any?>()
        assertNull(SharedSpanStyle.hoist(listOf(span(0, 3, "fontWeight" to 700)), 3, alone))
        assertEquals(mapOf("fontWeight" to 700), alone)
        assertNull(SharedSpanStyle.hoist(null, 3, alone))
    }

    private enum class Overflow { VISIBLE, HIDDEN, SCROLL }

    @Test
    fun hiddenAndScrollClip() {
        // Feature spec 010, rule 17: ReactViewGroup answers with a string, the text view with an enum.
        assertTrue(ReactNativeViews.overflowClips("hidden"))
        assertTrue(ReactNativeViews.overflowClips("scroll"))
        assertFalse(ReactNativeViews.overflowClips("visible"))
        assertFalse(ReactNativeViews.overflowClips(null))
        assertTrue(ReactNativeViews.overflowClips(Overflow.HIDDEN))
        assertTrue(ReactNativeViews.overflowClips(Overflow.SCROLL))
        assertFalse(ReactNativeViews.overflowClips(Overflow.VISIBLE))
    }

    @Test
    fun thePreparedLayoutIsFoundByItsType() {
        // Feature spec 010, rule 6: a shrunk app renames the members and keeps the class.
        val access = PreparedAccess.of(ShrunkTextView::class.java)
        assertNotNull(access)
        // A view with no prepared layout yet, and a prepared layout with no layout, have no text.
        assertNull(access!!.read(ShrunkTextView(null)) { false })
        assertNull(access.read(ShrunkTextView(PreparedLayout(null, 0, 0f, IntArray(0), 0, 0))) { false })
        // A class that lacks a prepared layout is read by the native rules (rule 1).
        assertNull(PreparedAccess.of(NoPreparedLayout::class.java))
        assertNull(PreparedAccess.of(String::class.java))
    }

    @Test
    fun aScaleTypeIsAFit() {
        // Feature spec 010, rule 18, by the names Fresco gives its scale types.
        class Scale(
            private val name: String,
        ) {
            override fun toString(): String = name
        }
        assertEquals("cover", ReactNativeViews.fitOf(Scale("center_crop")))
        assertEquals("fill", ReactNativeViews.fitOf(Scale("fit_xy")))
        assertNull(ReactNativeViews.fitOf(Scale("fit_center")))
        assertNull(ReactNativeViews.fitOf(Scale("center_inside")))
        assertNull(ReactNativeViews.fitOf(null))
    }

    @Test
    fun onlyAWebAddressIsAnImagesAddress() {
        // Feature spec 010, rule 18: a picture of the app's own has no address to record.
        assertEquals("https://cdn.example.com/a.png", ReactNativeViews.networkAddress("https://cdn.example.com/a.png"))
        assertEquals(
            "http://10.0.2.2:8081/assets/a.png?platform=android",
            ReactNativeViews.networkAddress("http://10.0.2.2:8081/assets/a.png?platform=android"),
        )
        assertNull(ReactNativeViews.networkAddress("src_assets_a"))
        assertNull(ReactNativeViews.networkAddress("file:///data/a.png"))
        assertNull(ReactNativeViews.networkAddress("data:image/png;base64,AAAA"))
        assertNull(ReactNativeViews.networkAddress("https://"))
        assertNull(ReactNativeViews.networkAddress(null))
    }
}

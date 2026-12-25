package io.rrmobile.android

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.util.Base64
import android.widget.CheckedTextView
import android.widget.LinearLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * A `CheckedTextView` is the text it is, with its check mark where the view draws it (feature
 * spec 007, rule 24): the platform's marks are small vector drawables in one color, recorded with
 * their pixels (feature spec 005).
 */
@RunWith(AndroidJUnit4::class)
class ViewsCheckedTextTest : ViewsRecorderTest() {
    private val names = listOf("checked_off", "checked_on", "checked_tinted", "checked_disabled", "checked_rtl")

    private fun pictureOf(image: Map<*, *>): Bitmap {
        val src = image["src"] as? String ?: throw AssertionError("no src in $image")
        assertTrue(src, src.startsWith("data:image/png;base64,"))
        val bytes = Base64.decode(src.removePrefix("data:image/png;base64,"), Base64.DEFAULT)
        val options = BitmapFactory.Options().also { it.inPremultiplied = false }
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options) ?: throw AssertionError("not a PNG")
    }

    private fun colorsOf(bitmap: Bitmap): Set<Int> {
        val pixels = IntArray(bitmap.width * bitmap.height)
        bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        return pixels.filter { it ushr 24 != 0 }.map { it and 0xFFFFFF }.toSet()
    }

    /** The text and the mark of a checked text, which is a `view` that holds the two, in the order they are drawn. */
    private fun partsOf(
        all: List<Map<*, *>>,
        name: String,
    ): Pair<Map<*, *>, Map<*, *>> {
        val view = all.tagged(name)
        assertEquals(name, "view", view["type"])
        val parts = children(view)
        assertEquals("$name holds $parts", listOf("text", "image"), parts.map { it["type"] })
        return parts[0] to parts[1]
    }

    @Test
    fun theMarkIsAPictureAtTheEnd() {
        val screen = showLayout(R.layout.views_checked_text) as LinearLayout
        val all = recorded("views-checked-text")
        val marks = HashMap<String, Map<*, *>>()
        for ((index, name) in names.withIndex()) {
            val (text, mark) = partsOf(all, name)
            val view = screen.getChildAt(index) as CheckedTextView
            val drawable = view.checkMarkDrawable
            marks[name] = mark
            // A picture of the platform's own: a small vector drawable in one color.
            assertNotNull(name, pictureOf(mark))
            assertEquals("fill", mark["fit"])
            // As large as the mark, in the middle of the line, as the view's gravity says.
            assertEquals(name, drawable.intrinsicWidth / density, mark.float("width"), 0.2f)
            assertEquals(name, drawable.intrinsicHeight / density, mark.float("height"), 0.2f)
            assertEquals(name, (48f - mark.float("height")) / 2f, mark.float("y"), 0.6f)
            val width = all.tagged(name).float("width")
            if (name == "checked_rtl") {
                // The end is on the left, inside the padding.
                assertEquals(12f, mark.float("x"), 0.2f)
                assertTrue(text.float("x") >= mark.float("x") + mark.float("width") - 0.2f)
            } else {
                assertEquals(width - 12f, mark.float("x") + mark.float("width"), 0.2f)
                assertEquals(16f, text.float("x"), 0.2f)
                assertTrue(text.float("x") + text.float("width") <= mark.float("x") + 0.2f)
            }
        }
        // Checked and not checked are two marks.
        assertNotEquals(marks["checked_off"]!!["src"], marks["checked_on"]!!["src"])
        // A tint the view gives its mark is the mark's color.
        assertEquals(setOf(0xFF00FF), colorsOf(pictureOf(marks["checked_tinted"]!!)))
        // A text that is not enabled says so, and its mark is fainter.
        assertEquals(true, all.tagged("checked_disabled")["disabled"])
        assertNotEquals(marks["checked_on"]!!["src"], marks["checked_disabled"]!!["src"])
    }

    @Test
    fun theMarkFollowsTheCheckedState() {
        val screen = showLayout(R.layout.views_checked_text) as LinearLayout
        val all = recorded("views-checked-toggle")
        val (_, off) = partsOf(all, "checked_off")
        val (_, on) = partsOf(all, "checked_on")
        val mark = events.size
        // The platform's mark moves from one state to the other: what it shows once it has ended is recorded.
        val row = screen.getChildAt(0) as CheckedTextView
        onUi(screen) { row.isChecked = true }
        Thread.sleep(1000)
        drawn(screen)
        settle()
        val changes = since(mark).incremental(0).flatMap { it.list("attributes") }.filter { it["id"] == off["id"] }
        assertTrue("changes $changes", changes.isNotEmpty())
        val now = (changes.last()["attributes"] as Map<*, *>)["src"]
        assertNotEquals(off["src"], now)
        // It shows what a mark that was checked from the start shows.
        assertEquals(on["src"], now)
        assertReplayMatches("views-checked-toggle")

        // And back.
        val back = events.size
        onUi(screen) { row.isChecked = false }
        Thread.sleep(1000)
        drawn(screen)
        settle()
        val again = since(back).incremental(0).flatMap { it.list("attributes") }.filter { it["id"] == off["id"] }
        assertTrue("changes $again", again.isNotEmpty())
        assertNotEquals(now, (again.last()["attributes"] as Map<*, *>)["src"])
        assertReplayMatches("views-checked-untoggle")
    }
}

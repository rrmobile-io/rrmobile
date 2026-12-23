@file:OptIn(RRMobileGuestApi::class)

package io.rrmobile.android

import android.content.Context
import android.graphics.Color
import android.view.View
import android.widget.LinearLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.guest.Guest
import io.rrmobile.android.guest.GuestHost
import io.rrmobile.android.guest.GuestListener
import io.rrmobile.android.guest.RRMobileGuestApi
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * The view of a guest among Android Views (feature spec 012; specs/platforms/android.md, "A
 * guest"). A plain view stands for the one Flutter draws into, and the test is its guest.
 */
@RunWith(AndroidJUnit4::class)
class ViewsGuestTest : ViewsRecorderTest() {
    private var guest: Guest? = null

    @After
    fun leave() {
        rule.runOnUiThread { guest?.leave() }
    }

    /**
     * Joins as a guest that draws into [view]. As a real guest does, it hands over its subtree,
     * with one text, each time a recording starts.
     */
    private fun join(view: View): Guest {
        var joined: Guest? = null
        rule.runOnUiThread {
            val made = GuestHost.join(object : GuestListener {
                override fun onRecording(options: Map<String, Any?>?) {
                    val guest = joined ?: return
                    if (options != null) guest.tree(subtree(guest.idBase), "material")
                }

                override fun onTreeWanted() = Unit
            })
            made.setView(view)
            joined = made
        }
        return joined!!.also { guest = it }
    }

    private fun subtree(base: Long): Map<String, Any?> = linkedMapOf(
        "id" to base + 1,
        "type" to "view",
        "x" to 0,
        "y" to 0,
        "width" to 120,
        "height" to 80,
        "children" to listOf(
            linkedMapOf("id" to base + 2, "type" to "text", "x" to 8, "y" to 8, "width" to 100, "height" to 20, "text" to "Drawn by the guest"),
        ),
    )

    private fun screen(context: Context, mark: (View) -> Unit = {}): LinearLayout {
        val column = column(context, text(context, "title", "Native title"))
        val wrap = LinearLayout(context).named("wrap")
        wrap.addView(box(context, "stage", Color.WHITE, 120f, 80f))
        column.addView(wrap)
        mark(wrap)
        return column
    }

    @Test
    fun theSubtreeOfAGuestIsUnderItsView() {
        val shown = showView { screen(it) }
        val base = join(stage(shown)).idBase
        val all = recorded("views-guest")
        val stage = all.tagged("stage")
        assertEquals("view", stage["type"])
        val root = children(stage).single()
        assertEquals(base + 1, (root["id"] as Number).toLong())
        assertEquals("Drawn by the guest", children(root).single()["text"])
        // What the host reads itself is beside it, with IDs of its own.
        assertEquals("Native title", all.tagged("title")["text"])
        assertTrue((all.tagged("title")["id"] as Number).toLong() < base)
    }

    @Test
    fun aMaskAroundAGuestsViewHidesWhatTheGuestShows() {
        val shown = showView { context -> screen(context) { it.rrMask() } }
        join(stage(shown))
        val all = recorded("views-guest-mask")
        val stage = all.tagged("stage")
        // The mask does not reach what the guest read, so nothing of the guest is recorded.
        assertEquals("placeholder", stage["type"])
        assertEquals("flutter", stage["label"])
        assertNull(stage["children"])
        assertFalse(events[1].toJson().contains("Drawn by the guest"))
        // Nor is what the guest hands over from now on.
        val before = events.size
        val base = guest!!.idBase
        rule.runOnUiThread {
            guest!!.change(
                linkedMapOf(
                    "source" to 0,
                    "removes" to emptyList<Any?>(),
                    "adds" to emptyList<Any?>(),
                    "texts" to listOf(linkedMapOf("id" to base + 2, "value" to "Changed by the guest")),
                    "attributes" to emptyList<Any?>(),
                ),
            )
        }
        val after = again("views-guest-mask-again")
        assertEquals("placeholder", after.tagged("stage")["type"])
        for (event in events.drop(before)) assertFalse(event.toJson().contains("by the guest"))
    }

    @Test
    fun anIgnoreOnAGuestsViewHidesItToo() {
        val shown = showView { screen(it) }
        val stage = stage(shown)
        rule.runOnUiThread { stage.rrIgnore() }
        join(stage)
        val all = recorded("views-guest-ignore")
        assertEquals("placeholder", all.tagged("stage")["type"])
        assertFalse(events[1].toJson().contains("Drawn by the guest"))
    }

    @Test
    fun aBlockOnAGuestsViewIsABlock() {
        val shown = showView { screen(it) }
        val stage = stage(shown)
        rule.runOnUiThread { stage.rrBlock() }
        join(stage)
        recorded("views-guest-block")
        assertFalse(events[1].toJson().contains("Drawn by the guest"))
        assertTrue(events[1].toJson().contains("\"blocked\""))
    }

    /** The view the guest draws into: the only child of the wrapper. */
    private fun stage(shown: LinearLayout): View = (shown.getChildAt(1) as LinearLayout).getChildAt(0)
}

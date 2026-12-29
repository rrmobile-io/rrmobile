package io.rrmobile.android

import android.content.Context
import android.graphics.Color
import android.graphics.Rect
import android.os.Build
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.view.WindowManager
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.FrameLayout
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/** A window that Android moves up to keep the focused input above the keyboard, as `adjustPan` asks for. */
@RunWith(AndroidJUnit4::class)
class ViewsPushedWindowTest : ViewsRecorderTest() {
    private fun <T> onMain(block: () -> T): T {
        var result: T? = null
        rule.runOnUiThread { result = block() }
        @Suppress("UNCHECKED_CAST")
        return result as T
    }

    private fun screenY(view: View): Int = onMain { IntArray(2).also { view.getLocationOnScreen(it) }[1] }

    /** How much of the bottom of the screen the keyboard covers, in pixels. */
    private fun keyboard(decor: View): Int =
        onMain {
            if (Build.VERSION.SDK_INT >= 30) {
                decor.rootWindowInsets.getInsets(WindowInsets.Type.ime()).bottom
            } else {
                decor.height - Rect().also { decor.getWindowVisibleDisplayFrame(it) }.bottom
            }
        }

    /** Where the recording has the wireframe with the identifier [name], measured from the root wireframe. */
    private fun recordedY(
        wireframe: Map<*, *>,
        name: String,
    ): Float? {
        val y = (wireframe["y"] as? Number)?.toFloat() ?: 0f
        if (wireframe["identifier"] == name) return y
        val scrolled = (wireframe["scrollY"] as? Number)?.toFloat() ?: 0f
        return children(wireframe).firstNotNullOfOrNull { recordedY(it, name) }?.let { it + y - scrolled }
    }

    private fun played(): Map<*, *> {
        val replay = Replay(events[1].data["node"] as Map<*, *>)
        for (event in events.toList().drop(2)) replay.apply(event)
        return replay.root
    }

    private fun keyboards(): List<Map<*, *>> =
        events.filter { it.type == 6 && it.data["plugin"] == "rrmobile/keyboard@1" }.map { it.data["payload"] as Map<*, *> }

    @Test
    fun theKeyboardPushesTheWindow() {
        @Suppress("DEPRECATION") // The mode of many older apps. It works on every Android there is.
        onMain { rule.activity.window.setSoftInputMode(WindowManager.LayoutParams.SOFT_INPUT_ADJUST_PAN) }
        var made: EditText? = null
        var mark: View? = null
        showView { context ->
            FrameLayout(context).also { frame ->
                frame.rrIdentifier("screen")
                val field = EditText(context).named("field")
                made = field
                val place = FrameLayout.LayoutParams(px(200f), px(56f), Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL)
                place.bottomMargin = px(80f)
                frame.addView(field, place)
                // An input is recorded where its text is. A plain view says more simply where things are.
                val sign = box(context, "sign", Color.RED)
                mark = sign
                frame.addView(sign, FrameLayout.LayoutParams(px(40f), px(40f), Gravity.BOTTOM))
            }
        }
        val field = made!!
        val sign = mark!!
        val decor = rule.activity.window.decorView
        val manager = application.getSystemService(Context.INPUT_METHOD_SERVICE) as InputMethodManager
        record()
        val before = screenY(sign)
        onMain {
            field.requestFocus()
            manager.showSoftInput(field, 0)
        }
        val pushed = runCatching { waitFor("the push", 5000) { screenY(decor) < 0 } }.isSuccess
        assumeTrue("no on-screen keyboard on this device", pushed)
        waitFor("the keyboard event") { keyboards().isNotEmpty() }
        settle(600)

        // Everything is where the screen shows it, and the text of the field is above the keyboard.
        val onScreen = screenY(field)
        assertEquals(before + screenY(decor), screenY(sign))
        assertEquals(screenY(sign) / density, recordedY(played(), "sign")!!, 0.2f)
        val covered = keyboard(decor)
        val shown = keyboards().last()
        assertEquals(true, shown["visible"])
        assertEquals(covered / density, shown["height"] as Float, 0.11f)
        assertTrue(onScreen + field.height / 2 < decor.height - covered)
        assertReplayMatches("pushed")

        // A touch is where the finger was, on what it was on.
        val start = events.size
        val x = decor.width / 2
        val y = onScreen + field.height / 2
        InstrumentationRegistry
            .getInstrumentation()
            .uiAutomation
            .executeShellCommand("input tap $x $y")
            .close()
        waitFor("the touch") { since(start).incremental(2).any { it["type"] == 7 } }
        val touch = since(start).incremental(2).first { it["type"] == 7 }
        assertEquals(y / density, (touch["y"] as Number).toFloat(), 0.2f)
        assertEquals(latestSnapshot().tagged("field")["id"], touch["id"])

        // The window goes back when the keyboard closes.
        onMain { manager.hideSoftInputFromWindow(decor.windowToken, 0) }
        waitFor("the window to go back") { screenY(decor) == 0 }
        waitFor("the keyboard to close") { keyboards().last()["visible"] == false }
        settle(600)
        assertEquals(before / density, recordedY(played(), "sign")!!, 0.2f)
        assertReplayMatches("back")
    }
}

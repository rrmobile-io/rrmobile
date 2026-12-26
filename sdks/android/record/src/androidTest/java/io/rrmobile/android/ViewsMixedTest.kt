package io.rrmobile.android

import android.text.InputType
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.material3.Text
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.viewinterop.AndroidView
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.compose.rrBlock
import io.rrmobile.android.compose.rrMask
import io.rrmobile.android.compose.rrUnmask
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import android.graphics.Color as AndroidColor

/** Screens that mix Android views and Compose, both ways (feature spec 007, rules 2 and 3). */
@RunWith(AndroidJUnit4::class)
class ViewsMixedTest : ViewsRecorderTest() {
    @Test
    fun composeInsideViews() {
        showView { context ->
            column(
                context,
                text(context, "above", "Above"),
                LinearLayout(context).named("host").also {
                    it.setBackgroundColor(AndroidColor.WHITE)
                    it.setPadding(px(10f), px(20f), 0, 0)
                    it.addView(
                        ComposeView(context).apply {
                            setContent {
                                Column(Modifier.testTag("composed").background(Color.Yellow)) {
                                    Text("In Compose", Modifier.testTag("label"))
                                    BasicTextField(rememberTextFieldState("typed"), Modifier.testTag("field"))
                                }
                            }
                        },
                    )
                },
                text(context, "below", "Below"),
            )
        }
        rule.waitForIdle()
        val all = recorded("mixed-compose-in-views", RecordOptions { maskAllInputs = false })
        // The composables are recorded in the place of the view that shows them, inside the layout's wireframe.
        val host = all.tagged("host")
        assertEquals("#ffffff", host.style()["backgroundColor"])
        val composed = all.tagged("composed")
        assertEquals(host["id"], all.holderOf(composed)["id"])
        assertEquals("#ffff00", composed.style()["backgroundColor"])
        assertEquals(10f, composed.float("x"), 0.3f)
        assertEquals(20f, composed.float("y"), 0.3f)
        assertEquals("In Compose", all.tagged("label")["text"])
        assertEquals("input", all.tagged("field")["type"])
        assertEquals("typed", all.tagged("field")["value"])
        // One tree, in the order it is drawn, and an ID is unique across both toolkits.
        assertEquals(listOf("above", "host", "below"), children(all.tagged("screen")).map { it["identifier"] })
        assertEquals(all.size, all.map { it["id"] }.toSet().size)
    }

    @Test
    fun viewsInsideCompose() {
        show {
            Text("Before", Modifier.testTag("before"))
            AndroidView(
                { context ->
                    LinearLayout(context).apply {
                        orientation = LinearLayout.VERTICAL
                        setBackgroundColor(AndroidColor.CYAN)
                        addView(
                            TextView(context).apply {
                                text = "A native text"
                                rrIdentifier("native_text")
                            },
                        )
                        addView(
                            EditText(context).apply {
                                inputType = InputType.TYPE_CLASS_TEXT
                                setText("native value")
                                background = null
                                rrIdentifier("native_field")
                            },
                        )
                    }
                },
                Modifier.testTag("island").padding(start = 12.dp),
            )
            // What the composable around a view draws is recorded around the view.
            AndroidView(
                { context -> TextView(context).apply { text = "Framed" } },
                Modifier.testTag("framed").background(Color.Red).padding(6.dp),
            )
            Text("After", Modifier.testTag("after"))
        }
        val all = recorded("mixed-views-in-compose", RecordOptions { maskAllInputs = false })
        // The Android view is recorded in its place, by the rules for views. A view with no
        // identifier of its own has the composable's.
        val island = all.tagged("island")
        assertEquals("view", island["type"])
        assertEquals("#00ffff", island.style()["backgroundColor"])
        assertEquals(12f, island.float("x"), 0.3f)
        assertEquals(all.tagged("before").float("y") + all.tagged("before").float("height"), island.float("y"), 0.5f)
        assertEquals(listOf("native_text", "native_field"), children(island).map { it["identifier"] })
        assertEquals("A native text", all.tagged("native_text")["text"])
        assertEquals("input", all.tagged("native_field")["type"])
        assertEquals("native value", all.tagged("native_field")["value"])

        // As in Compose, the identifier belongs to the innermost box: the text. The background
        // the composable draws around it is a view that holds it.
        val framed = all.tagged("framed")
        assertEquals("Framed", framed["text"])
        assertEquals(6f, framed.float("x"), 0.3f)
        assertEquals(6f, framed.float("y"), 0.3f)
        val frame = all.holderOf(framed)
        assertEquals("view", frame["type"])
        assertEquals("#ff0000", frame.style()["backgroundColor"])

        assertEquals(listOf("before", "island", null, "after"), children(all.tagged("screen")).map { it["identifier"] })
        assertEquals(all.size, all.map { it["id"] }.toSet().size)
    }

    @Test
    fun aTouchIsPlacedAcrossBothToolkits() {
        var native: TextView? = null
        var plain: TextView? = null
        var host: LinearLayout? = null
        showView { context ->
            column(
                context,
                text(context, "plain", "A plain view").also {
                    it.setPadding(0, px(100f), 0, px(10f))
                    plain = it
                },
                LinearLayout(context).named("host").also {
                    it.orientation = LinearLayout.VERTICAL
                    host = it
                    it.addView(
                        ComposeView(context).apply {
                            setContent {
                                Column {
                                    Text("Composed", Modifier.testTag("composed").padding(8.dp))
                                    AndroidView({ inner ->
                                        TextView(inner).apply {
                                            text = "Native again"
                                            setPadding(20, 20, 20, 20)
                                            rrIdentifier("native")
                                            native = this
                                        }
                                    })
                                }
                            }
                        },
                    )
                },
            )
        }
        rule.waitForIdle()
        val all = recorded("mixed-touch")

        fun tapped(
            x: Float,
            y: Float,
        ): Any? {
            val mark = events.size
            val down = android.os.SystemClock.uptimeMillis()
            val instrumentation =
                androidx.test.platform.app.InstrumentationRegistry
                    .getInstrumentation()
            instrumentation.sendPointerSync(android.view.MotionEvent.obtain(down, down, android.view.MotionEvent.ACTION_DOWN, x, y, 0))
            instrumentation.sendPointerSync(android.view.MotionEvent.obtain(down, down + 20, android.view.MotionEvent.ACTION_UP, x, y, 0))
            waitFor("the touch") { since(mark).incremental(2).isNotEmpty() }
            settle()
            return since(mark).incremental(2).first()["id"]
        }

        fun centre(view: android.view.View): Pair<Float, Float> {
            val at = IntArray(2)
            rule.runOnUiThread { view.getLocationOnScreen(at) }
            return at[0] + view.width / 2f to at[1] + view.height / 2f
        }
        // A view, a composable inside a view, and a view inside that composable: each touch
        // lands on the wireframe of what is under the finger.
        val onPlain = centre(plain!!)
        assertEquals(all.tagged("plain")["id"], tapped(onPlain.first, onPlain.second))
        val onNative = centre(native!!)
        assertEquals(all.tagged("native")["id"], tapped(onNative.first, onNative.second))
        val hostAt = IntArray(2)
        rule.runOnUiThread { host!!.getLocationOnScreen(hostAt) }
        val composed = all.tagged("composed")
        assertEquals(
            composed["id"],
            tapped(hostAt[0] + px(8f) + px(composed.float("width")) / 2f, hostAt[1] + px(8f) + px(composed.float("height")) / 2f),
        )
    }

    @Test
    fun aMarkerOnAViewHoldsForComposeInsideIt() {
        showView { context ->
            fun compose(content: @androidx.compose.runtime.Composable () -> Unit) = ComposeView(context).apply { setContent(content) }
            column(
                context,
                // The acceptance check: a mask marker on a layout masks the texts of its composables.
                FrameLayout(context).named("masked").also {
                    it.rrMask()
                    it.addView(
                        compose {
                            Column {
                                Text("Ada Lovelace", Modifier.testTag("name"))
                                BasicTextField(rememberTextFieldState("London"), Modifier.testTag("city"))
                                Text("Shown", Modifier.testTag("shown").rrUnmask())
                            }
                        },
                    )
                },
                FrameLayout(context).named("unmasked").also {
                    it.tag = "rr-unmask"
                    it.addView(compose { Text("ada@example.com", Modifier.testTag("email")) })
                },
                FrameLayout(context).named("blocked").also {
                    it.rrBlock()
                    it.addView(compose { Text("Hidden entirely") })
                },
                // A selector on the view's identifier holds for them as well.
                FrameLayout(context).named("order_summary").also { it.addView(compose { Text("Total 42", Modifier.testTag("total")) }) },
            )
        }
        rule.waitForIdle()
        val all =
            recorded(
                "mixed-privacy-views",
                RecordOptions {
                    maskAllInputs = false
                    maskTextSelector = listOf(Regex("^order_"))
                },
            )
        assertEquals("*** ********", all.tagged("name")["text"])
        assertEquals("******", all.tagged("city")["value"])
        assertEquals("Shown", all.tagged("shown")["text"])
        assertEquals("ada@example.com", all.tagged("email")["text"])
        val blocked = all.single { it["type"] == "placeholder" }
        assertEquals("blocked", blocked["label"])
        assertNull(blocked["children"])
        assertEquals("***** **", all.tagged("total")["text"])
        val json = events[1].toJson()
        for (secret in listOf("Ada Lovelace", "London", "Hidden entirely", "Total 42")) assertFalse(secret, json.contains(secret))
    }

    @Test
    fun aMarkerOnAComposableHoldsForAViewInsideIt() {
        show {
            Column(Modifier.testTag("masked").rrMask()) {
                AndroidView({ context ->
                    LinearLayout(context).apply {
                        orientation = LinearLayout.VERTICAL
                        addView(
                            TextView(context).apply {
                                text = "Grace Hopper"
                                rrIdentifier("name")
                            },
                        )
                        addView(
                            EditText(context).apply {
                                setText("Arlington")
                                rrIdentifier("city")
                            },
                        )
                        addView(
                            TextView(context).apply {
                                text = "Shown"
                                rrIdentifier("shown")
                                rrUnmask()
                            },
                        )
                    }
                })
            }
            Box(Modifier.rrUnmask()) {
                AndroidView({ context -> TextView(context).apply { text = "grace@example.com" } }, Modifier.testTag("email"))
            }
            Box(Modifier.size(40.dp, 30.dp).rrBlock()) {
                AndroidView({ context -> TextView(context).apply { text = "Hidden entirely" } })
            }
            // A selector on the composable's test tag, and a keyword in it.
            AndroidView({ context -> TextView(context).apply { text = "Total 42" } }, Modifier.testTag("order_total"))
            AndroidView({ context -> TextView(context).apply { text = "4111" } }, Modifier.testTag("card_number"))
            AndroidView(
                { context -> FrameLayout(context).apply { addView(TextView(context).apply { text = "Buy now" }) } },
                Modifier.testTag("ad"),
            )
        }
        val options =
            RecordOptions {
                maskAllInputs = false
                maskTextSelector = listOf(Regex("^order_"))
                blockSelector = listOf("ad")
            }
        val all = recorded("mixed-privacy-compose", options)
        assertEquals("***** ******", all.tagged("name")["text"])
        assertEquals("*********", all.tagged("city")["value"])
        assertEquals(true, all.tagged("city")["masked"])
        assertEquals("Shown", all.tagged("shown")["text"])
        assertEquals("grace@example.com", all.tagged("email")["text"])
        assertEquals("***** **", all.tagged("order_total")["text"])
        assertEquals("****", all.tagged("card_number")["text"])
        val blocked = all.filter { it["type"] == "placeholder" }
        assertEquals(listOf("blocked", "blocked"), blocked.map { it["label"] })
        assertTrue(blocked.all { it["children"] == null })
        val json = events[1].toJson()
        for (secret in listOf("Grace Hopper", "Arlington", "Hidden entirely", "Total 42", "4111", "Buy now")) {
            assertFalse(
                secret,
                json.contains(secret),
            )
        }
    }
}

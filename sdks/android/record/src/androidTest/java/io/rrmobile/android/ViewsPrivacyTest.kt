package io.rrmobile.android

import android.graphics.Color
import android.os.Build
import android.text.InputType
import android.view.View
import android.view.ViewGroup
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.rrmobile.android.test.R
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Block, mask, unmask, ignore, selectors, keywords, patterns, passwords and identifiers on real
 * Android views (feature spec 007, rules 35 to 39): the same checks as [PrivacyTest] makes on
 * Compose views, with the markers and identifiers of a view.
 */
@RunWith(AndroidJUnit4::class)
class ViewsPrivacyTest : ViewsRecorderTest() {
    private fun editor(
        context: android.content.Context,
        name: String,
        value: String,
        type: Int = InputType.TYPE_CLASS_TEXT,
    ): EditText {
        val view = EditText(context)
        view.inputType = type
        view.setText(value)
        return view.named(name)
    }

    @Test
    fun defaults() {
        showLayout(R.layout.views_privacy)
        val all = recorded("views-privacy-defaults")
        // Ordinary text is recorded as it is.
        assertEquals("Hello", all.tagged("greeting")["text"])
        assertNull(all.tagged("greeting")["masked"])
        // A keyword in the name of the view's ID, and a pattern in the text itself, mask the text.
        assertEquals("**** ****", all.tagged("card_number")["text"])
        assertEquals(true, all.tagged("card_number")["masked"])
        assertEquals("***************", all.tagged("contact")["text"])
        // Every input is masked unless an option says otherwise.
        assertEquals("*****", all.tagged("note")["value"])
        assertEquals(true, all.tagged("note")["masked"])
        assertEquals("password", all.tagged("pass")["inputType"])
        assertEquals("*******", all.tagged("pass")["value"])
        val json = events[1].toJson()
        for (secret in listOf("1234 5678", "typed", "hunter2", "Hidden")) assertFalse(secret, json.contains(secret))
    }

    @Test
    fun markersInALayout() {
        showLayout(R.layout.views_privacy)
        val all = recorded("views-privacy-layout", RecordOptions(maskAllInputs = false))
        // A blocked view is a placeholder of the same size, with nothing else about it: by a
        // word of its tag, and by a keyed tag.
        val blocked = all.filter { it["label"] == "blocked" }
        assertEquals(2, blocked.size)
        for (placeholder in blocked) {
            assertEquals("placeholder", placeholder["type"])
            assertNull(placeholder["identifier"])
            assertNull(placeholder["children"])
        }
        assertEquals(listOf(40f, 30f), listOf(blocked[0].float("width"), blocked[0].float("height")).map { Math.round(it).toFloat() })
        assertEquals(listOf(50f, 20f), listOf(blocked[1].float("width"), blocked[1].float("height")).map { Math.round(it).toFloat() })
        assertFalse(events[1].toJson().contains("Hidden"))

        // A mask marker masks everything inside it, until an unmask marker further in.
        assertEquals("*** ********", all.tagged("name")["text"])
        assertEquals("******", all.tagged("city")["value"])
        assertEquals(true, all.tagged("city")["masked"])
        assertEquals("Shown", all.tagged("shown")["text"])

        // An unmask marker beats keywords and patterns, but never unmasks a password inside it.
        assertEquals("ada@example.com", all.tagged("email")["text"])
        assertEquals("*******", all.tagged("outer_pass")["value"])
        // Only an unmask marker on the password input itself does.
        assertEquals("opensesame", all.tagged("own_pass")["value"])
        assertNull(all.tagged("own_pass")["masked"])
        // A keyed tag with a value of false is no marker.
        assertEquals("Plain", all.tagged("not_marked")["text"])

        // The identifier is the name of the view's ID, unless the layout gives another one.
        assertEquals("Total", all.tagged("total")["text"])
        assertTrue(all.none { it["identifier"] == "label_7" })
        // An ID of the platform itself is no identifier.
        assertNull(all.single { it["text"] == "Platform" }["identifier"])
        assertTrue(all.none { it["identifier"] == "text1" || it["identifier"] == "content" })
    }

    @Test
    fun markersInCode() {
        var masked: LinearLayout? = null
        var blocked: View? = null
        val screen =
            showView { context ->
                column(
                    context,
                    FrameLayout(context).named("blocked").also {
                        it.layoutParams = ViewGroup.LayoutParams(px(40f), px(30f))
                        it.addView(text(context, "inside_blocked", "Hidden entirely"))
                        it.rrBlock()
                        blocked = it
                    },
                    LinearLayout(context).named("masked").also {
                        it.orientation = LinearLayout.VERTICAL
                        it.addView(text(context, "name", "Ada Lovelace"))
                        it.addView(editor(context, "city", "London"))
                        it.addView(text(context, "shown", "Shown").also { shown -> shown.rrUnmask() })
                        // A text with a background is a view that holds its text: the marker holds for the text.
                        it.addView(text(context, "badge", "Gold member").also { badge -> badge.setBackgroundColor(Color.YELLOW) })
                        it.rrMask()
                        masked = it
                    },
                    LinearLayout(context).named("unmasked").also {
                        it.orientation = LinearLayout.VERTICAL
                        it.addView(text(context, "email", "ada@example.com"))
                        it
                            .addView(
                                editor(
                                    context,
                                    "outer_pass",
                                    "hunter2",
                                    InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD,
                                ),
                            )
                        it.rrUnmask()
                    },
                    editor(context, "own_pass", "opensesame", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD).also {
                        it.rrUnmask()
                    },
                    // Mask on the same view wins over unmask.
                    editor(context, "both_pass", "hunter3", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_PASSWORD).also {
                        it.rrUnmask()
                        it.rrMask()
                    },
                    // A marker that was taken off again is no marker.
                    text(context, "off", "Plain").also {
                        it.rrMask()
                        it.rrMask(false)
                    },
                )
            }
        val all = recorded("views-privacy-code", RecordOptions(maskAllInputs = false))
        val placeholder = all.single { it["label"] == "blocked" }
        assertEquals("placeholder", placeholder["type"])
        assertEquals(40f, placeholder.float("width"), 0.3f)
        assertEquals(30f, placeholder.float("height"), 0.3f)
        assertNull(placeholder["identifier"])
        assertNull(placeholder["children"])
        assertFalse(events[1].toJson().contains("Hidden entirely"))

        assertEquals("*** ********", all.tagged("name")["text"])
        assertEquals("******", all.tagged("city")["value"])
        assertEquals(true, all.tagged("city")["masked"])
        assertEquals("Shown", all.tagged("shown")["text"])
        assertEquals("**** ******", children(all.tagged("badge")).single()["text"])

        assertEquals("ada@example.com", all.tagged("email")["text"])
        assertEquals("*******", all.tagged("outer_pass")["value"])
        assertEquals("opensesame", all.tagged("own_pass")["value"])
        assertNull(all.tagged("own_pass")["masked"])
        assertEquals("*******", all.tagged("both_pass")["value"])
        assertEquals("Plain", all.tagged("off")["text"])

        // Taking a marker off shows the view at the next reading.
        onUi(screen) {
            masked!!.rrMask(false)
            blocked!!.rrBlock(false)
        }
        val after = again("views-privacy-code-off")
        assertEquals("Ada Lovelace", after.tagged("name")["text"])
        assertEquals("London", after.tagged("city")["value"])
        assertEquals("Hidden entirely", after.tagged("inside_blocked")["text"])
        assertEquals("view", after.tagged("blocked")["type"])
    }

    @Test
    fun sensitiveContent() {
        // Android marks a view as sensitive from Android 15 on.
        assumeTrue(Build.VERSION.SDK_INT >= 35)
        showView { context ->
            column(
                context,
                text(context, "sensitive", "Private note").also { it.contentSensitivity = View.CONTENT_SENSITIVITY_SENSITIVE },
                // It holds for the views inside, as the mask marker does.
                LinearLayout(context).also {
                    it.contentSensitivity = View.CONTENT_SENSITIVITY_SENSITIVE
                    it.addView(text(context, "inside_sensitive", "Inner note"))
                },
                text(context, "sensitive_shown", "Public note").also {
                    it.contentSensitivity = View.CONTENT_SENSITIVITY_SENSITIVE
                    it.rrUnmask()
                },
                text(context, "not_sensitive", "Open note").also { it.contentSensitivity = View.CONTENT_SENSITIVITY_NOT_SENSITIVE },
            )
        }
        val all = recorded("views-privacy-sensitive")
        assertEquals("******* ****", all.tagged("sensitive")["text"])
        assertEquals("***** ****", all.tagged("inside_sensitive")["text"])
        assertEquals("Public note", all.tagged("sensitive_shown")["text"])
        assertEquals("Open note", all.tagged("not_sensitive")["text"])
    }

    @Test
    fun selectorsAndOptions() {
        val seen = ArrayList<String>()
        val options =
            RecordOptions(
                blockSelector = listOf("ad"),
                maskTextSelector = listOf(Regex("^order_")),
                maskAllInputs = false,
                maskInputOptions = mapOf(InputKind.Tel to true),
                maskTextKeywords = listOf("nickname"),
                maskTextPatterns = emptyList(),
                maskTextFn = { text, view ->
                    seen += "${view.kind}:${view.identifier}"
                    "#".repeat(text.length)
                },
                maskInputFn = { text, view ->
                    seen += "${view.kind}:${view.inputKind}"
                    text.take(1) + "…"
                },
            )
        showView { context ->
            column(
                context,
                FrameLayout(context).named("ad").also {
                    it.layoutParams = ViewGroup.LayoutParams(px(20f), px(20f))
                    it.addView(TextView(context).apply { text = "Buy now" })
                },
                LinearLayout(context).named("order_summary").also { it.addView(text(context, "total", "Total 42")) },
                text(context, "nickname", "Zed"),
                // The text of a view with a background belongs to the view: its identifier masks the text.
                text(context, "nickname_badge", "Zorro").also { it.setBackgroundColor(Color.YELLOW) },
                text(context, "contact", "ada@example.com"),
                text(context, "card_number", "1234"),
                editor(context, "tel", "5550100", InputType.TYPE_CLASS_PHONE),
                editor(context, "free", "free"),
            )
        }
        val all = recorded("views-privacy-selectors", options)
        assertEquals("blocked", all.single { it["type"] == "placeholder" }["label"])
        assertFalse(events[1].toJson().contains("Buy now"))
        assertEquals("########", all.tagged("total")["text"])
        assertEquals("###", all.tagged("nickname")["text"])
        assertEquals("#####", children(all.tagged("nickname_badge")).single()["text"])
        // The built-in keywords and patterns were replaced, so these are no longer masked.
        assertEquals("ada@example.com", all.tagged("contact")["text"])
        assertEquals("1234", all.tagged("card_number")["text"])
        // Only the kinds named in maskInputOptions are masked.
        assertEquals("5…", all.tagged("tel")["value"])
        assertEquals(true, all.tagged("tel")["masked"])
        assertEquals("free", all.tagged("free")["value"])
        assertNull(all.tagged("free")["masked"])
        // The app's functions are told which view a text belongs to.
        assertTrue(seen.toString(), seen.containsAll(listOf("Text:total", "Text:nickname", "Text:nickname_badge", "Input:Tel")))
    }

    @Test
    fun identifiers() {
        var renamed: TextView? = null
        val screen =
            showView { context ->
                column(
                    context,
                    // The name of the view's ID in the app's resources.
                    TextView(context).also {
                        it.id = R.id.account_number
                        it.text = "12345678"
                    },
                    // An identifier given in code wins over the ID.
                    TextView(context).also {
                        it.id = R.id.label_7
                        it.text = "Total"
                        it.rrIdentifier("total")
                        renamed = it
                    },
                    // An ID with no name, and no ID at all, are no identifier.
                    TextView(context).also {
                        it.id = View.generateViewId()
                        it.text = "Made at run time"
                    },
                    TextView(context).also { it.text = "No ID" },
                )
            }
        val all = recorded("views-identifiers")
        // The acceptance check: the identifier is the name of the ID, and the built-in keywords mask it.
        val account = all.tagged("account_number")
        assertEquals("text", account["type"])
        assertEquals("********", account["text"])
        assertEquals("Total", all.tagged("total")["text"])
        assertTrue(all.none { it["identifier"] == "label_7" })
        assertNull(all.single { it["text"] == "Made at run time" }["identifier"])
        assertNull(all.single { it["text"] == "No ID" }["identifier"])

        // Taking the identifier off again gives the view the name of its ID back.
        onUi(screen) { renamed!!.rrIdentifier(null) }
        val after = again("views-identifiers-off")
        assertEquals("Total", after.tagged("label_7")["text"])
        assertEquals(all.tagged("total")["id"], after.tagged("label_7")["id"])
    }
}

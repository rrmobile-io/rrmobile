package io.rrmobile.android

import android.content.Context
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.text.InputType
import android.text.method.PasswordTransformationMethod
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.inputmethod.EditorInfo
import android.widget.ArrayAdapter
import android.widget.EditText
import android.widget.NumberPicker
import android.widget.SearchView
import android.widget.Spinner
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.google.android.material.textfield.MaterialAutoCompleteTextView
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/** Text editors and spinners as inputs (feature spec 007, rules 21 to 23). */
@RunWith(AndroidJUnit4::class)
class ViewsInputTest : ViewsRecorderTest() {
    private fun editor(
        context: android.content.Context,
        name: String,
        type: Int,
        value: String = "",
    ): EditText {
        val view = EditText(context)
        view.inputType = type
        view.setText(value)
        view.background = null
        return view.named(name)
    }

    @Test
    fun theKindOfAnInput() {
        val text = InputType.TYPE_CLASS_TEXT
        showView { context ->
            column(
                context,
                editor(context, "none", InputType.TYPE_NULL),
                editor(context, "email", text or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS),
                editor(context, "web_email", text or InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS),
                editor(context, "number", InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_FLAG_DECIMAL),
                editor(context, "phone", InputType.TYPE_CLASS_PHONE),
                editor(context, "uri", text or InputType.TYPE_TEXT_VARIATION_URI),
                editor(context, "find", text).also { it.imeOptions = EditorInfo.IME_ACTION_SEARCH },
                editor(context, "lines", text or InputType.TYPE_TEXT_FLAG_MULTI_LINE),
                editor(context, "line", text),
                // An editor made with no input type takes several lines.
                EditText(context).named("default"),
                // The first row of the table that fits: an email field with the search action is an email field.
                editor(context, "email_search", text or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS).also {
                    it.imeOptions = EditorInfo.IME_ACTION_SEARCH
                },
                SearchView(context).also { it.setIconifiedByDefault(false) },
                // Material's exposed dropdown menu: a field nobody can type into.
                MaterialAutoCompleteTextView(context).named("dropdown").also {
                    it.inputType = InputType.TYPE_NULL
                    it.setText("Medium", false)
                },
            )
        }
        val all = recorded("views-input-kinds", RecordOptions { maskAllInputs = false })

        fun kind(name: String) = all.tagged(name).also { assertEquals("input", it["type"]) }["inputType"]
        assertEquals("select", kind("none"))
        assertEquals("email", kind("email"))
        assertEquals("email", kind("web_email"))
        assertEquals("number", kind("number"))
        assertEquals("tel", kind("phone"))
        assertEquals("url", kind("uri"))
        assertEquals("search", kind("find"))
        assertEquals("textarea", kind("lines"))
        assertEquals("text", kind("line"))
        assertEquals("textarea", kind("default"))
        assertEquals("email", kind("email_search"))
        // The field inside a SearchView is a search input, whatever its own settings say.
        assertEquals(2, all.count { it["inputType"] == "search" })
        assertEquals("select", kind("dropdown"))
        assertEquals("Medium", all.tagged("dropdown")["value"])
    }

    /** Feature spec 017, rules 41 to 43. */
    @Test
    fun keysOfTheKeyboard() {
        val text = InputType.TYPE_CLASS_TEXT
        var first: EditText? = null
        var last: EditText? = null

        fun keyed(
            context: Context,
            name: String,
            type: Int,
            options: Int,
        ) = editor(context, name, type).also { it.imeOptions = options }
        val screen =
            showView { context ->
                column(
                    context,
                    editor(context, "first", text).also { first = it },
                    keyed(context, "go", text, EditorInfo.IME_ACTION_GO),
                    keyed(context, "send", text, EditorInfo.IME_ACTION_SEND),
                    keyed(context, "find", text, EditorInfo.IME_ACTION_SEARCH),
                    keyed(context, "none", text, EditorInfo.IME_ACTION_NONE),
                    keyed(context, "plain", text, EditorInfo.IME_ACTION_DONE or EditorInfo.IME_FLAG_NO_ENTER_ACTION),
                    keyed(context, "lines", text or InputType.TYPE_TEXT_FLAG_MULTI_LINE, EditorInfo.IME_ACTION_SEND),
                    keyed(context, "secret", text or InputType.TYPE_TEXT_VARIATION_PASSWORD, EditorInfo.IME_ACTION_GO),
                    editor(context, "date", InputType.TYPE_CLASS_DATETIME or InputType.TYPE_DATETIME_VARIATION_DATE),
                    editor(context, "time", InputType.TYPE_CLASS_DATETIME or InputType.TYPE_DATETIME_VARIATION_TIME),
                    editor(context, "last", InputType.TYPE_CLASS_NUMBER).also { last = it },
                )
            }
        onUi(screen) { first!!.requestFocus() }
        val all = recorded("views-input-keys")
        assertEquals("next", all.tagged("first")["enterKey"])
        assertEquals("go", all.tagged("go")["enterKey"])
        assertEquals("send", all.tagged("send")["enterKey"])
        assertEquals("search", all.tagged("find")["enterKey"])
        for (name in listOf("none", "plain", "lines", "secret", "last")) assertNull(name, all.tagged(name)["enterKey"])
        assertEquals("date", all.tagged("date")["keyboard"])
        assertEquals("time", all.tagged("time")["keyboard"])
        for (name in listOf("first", "secret", "last")) assertNull(name, all.tagged(name)["keyboard"])

        // Android chooses done for the last one. The key of an editor stays known after the focus has left it.
        onUi(screen) { last!!.requestFocus() }
        val after = again("views-input-keys-last")
        assertEquals("done", after.tagged("last")["enterKey"])
        assertEquals("next", after.tagged("first")["enterKey"])
    }

    @Test
    fun passwords() {
        val text = InputType.TYPE_CLASS_TEXT
        var shown: EditText? = null
        val screen =
            showView { context ->
                column(
                    context,
                    editor(context, "text_password", text or InputType.TYPE_TEXT_VARIATION_PASSWORD, "hunter2"),
                    editor(context, "web_password", text or InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD, "hunter3"),
                    editor(context, "visible_password", text or InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD, "hunter4"),
                    editor(context, "pin", InputType.TYPE_CLASS_NUMBER or InputType.TYPE_NUMBER_VARIATION_PASSWORD, "1234"),
                    editor(context, "transformed", text, "hunter5").also {
                        it.transformationMethod = PasswordTransformationMethod.getInstance()
                    },
                    editor(context, "toggled", text or InputType.TYPE_TEXT_VARIATION_PASSWORD, "hunter6").also { shown = it },
                    editor(context, "open", text, "visible"),
                )
            }
        // Every input is recorded as it is, except a password.
        val all = recorded("views-passwords", RecordOptions { maskAllInputs = false })
        for ((name, length) in listOf(
            "text_password" to 7,
            "web_password" to 7,
            "visible_password" to 7,
            "pin" to 4,
            "transformed" to 7,
            "toggled" to 7,
        )) {
            val input = all.tagged(name)
            assertEquals(name, "password", input["inputType"])
            assertEquals(name, "*".repeat(length), input["value"])
            assertEquals(name, true, input["masked"])
        }
        assertEquals("visible", all.tagged("open")["value"])
        assertNull(all.tagged("open")["masked"])
        assertFalse(events[1].toJson().contains("hunter"))

        // An app shows a password by making the field a plain one. It is still a password.
        onUi(screen) {
            shown!!.inputType = text
            shown!!.transformationMethod = null
        }
        val after = again("views-passwords-shown")
        assertEquals("password", after.tagged("toggled")["inputType"])
        assertEquals("*******", after.tagged("toggled")["value"])
        assertFalse(events.joinToString { it.toJson() }.contains("hunter"))
    }

    @Test
    fun anInputHoldsItsHintAndItsDrawables() {
        showView { context ->
            val dot =
                GradientDrawable().also {
                    it.setColor(Color.RED)
                    it.setBounds(0, 0, px(16f), px(16f))
                }
            column(
                context,
                // An editor with a background is a view that holds the background and the input.
                editor(context, "boxed", InputType.TYPE_CLASS_TEXT, "typed").also {
                    it.background =
                        GradientDrawable().also { box ->
                            box.setColor(Color.WHITE)
                            box.cornerRadius = px(4f).toFloat()
                            box.setStroke(px(1f), Color.GRAY)
                        }
                    it.setPadding(px(12f), px(8f), px(12f), px(8f))
                    it.setTextColor(Color.rgb(0x22, 0x33, 0x44))
                    it.layoutParams = ViewGroup.LayoutParams(px(200f), ViewGroup.LayoutParams.WRAP_CONTENT)
                },
                editor(context, "empty", InputType.TYPE_CLASS_TEXT).also {
                    it.hint = "Search here"
                    it.setHintTextColor(Color.rgb(0x99, 0x99, 0x99))
                    it.setCompoundDrawables(dot, null, null, null)
                    it.compoundDrawablePadding = px(4f)
                    it.setPadding(px(6f), px(8f), px(6f), px(8f))
                    it.layoutParams = ViewGroup.LayoutParams(px(200f), ViewGroup.LayoutParams.WRAP_CONTENT)
                },
            )
        }
        val all = recorded("views-input-parts", RecordOptions { maskAllInputs = false })
        val boxed = all.tagged("boxed")
        assertEquals("view", boxed["type"])
        assertEquals("#ffffff", boxed.style()["backgroundColor"])
        assertEquals("#888888", boxed.style()["borderColor"])
        // The input is the box the letters are typed in, inside the padding.
        val input = children(boxed).single()
        assertEquals("input", input["type"])
        assertEquals("typed", input["value"])
        assertEquals("text", input["inputType"])
        assertEquals("#223344", input.style()["color"])
        assertEquals(12f, input.float("x"), 0.3f)
        assertEquals(8f, input.float("y"), 0.3f)
        assertEquals(176f, input.float("width"), 0.6f)
        assertEquals(boxed.float("height") - 16f, input.float("height"), 0.5f)

        // An editor with no background is the input, and its hint and drawables are its children.
        val empty = all.tagged("empty")
        assertEquals("input", empty["type"])
        assertEquals("", empty["value"])
        assertEquals(26f, empty.float("x"), 0.5f)
        val parts = children(empty)
        assertEquals(listOf("text", "view"), parts.map { it["type"] })
        assertEquals("Search here", parts[0]["text"])
        assertEquals("#999999", parts[0].style()["color"])
        assertEquals(0f, parts[0].float("x"), 0.3f)
        assertEquals(0f, parts[0].float("y"), 0.3f)
        // The drawable is where the view draws it: left of the input's box.
        assertEquals("#ff0000", parts[1].style()["backgroundColor"])
        assertEquals(-20f, parts[1].float("x"), 0.5f)
        assertEquals(16f, parts[1].float("width"), 0.3f)
    }

    @Test
    fun aHintSitsOnTheSideOfItsOwnLetters() {
        // Feature spec 007, rule 20: in a right-to-left field Android lays a Latin hint out from
        // the left, and an Arabic one from the right.
        showView { context ->
            val fields =
                listOf("latin" to "Search here", "arabic" to "\u0627\u0628\u062d\u062b").map { (name, hint) ->
                    editor(context, name, InputType.TYPE_CLASS_TEXT).also {
                        it.hint = hint
                        it.layoutDirection = View.LAYOUT_DIRECTION_RTL
                        it.layoutParams = ViewGroup.LayoutParams(px(200f), ViewGroup.LayoutParams.WRAP_CONTENT)
                    }
                }
            column(context, *fields.toTypedArray())
        }
        val all = recorded("views-input-hint-side")
        val latin = children(all.tagged("latin")).first { it["type"] == "text" }
        val arabic = children(all.tagged("arabic")).first { it["type"] == "text" }
        assertEquals("right", arabic.style()["textAlign"])
        if (Build.VERSION.SDK_INT >= 29) assertNull(latin.style()["textAlign"])
    }

    @Test
    fun typingAndFocus() {
        var email: EditText? = null
        var quiet: EditText? = null
        var marked: EditText? = null
        val screen =
            showView { context ->
                column(
                    context,
                    editor(context, "email", InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS).also { email = it },
                    editor(context, "quiet", InputType.TYPE_CLASS_TEXT).also {
                        it.rrIgnore()
                        quiet = it
                    },
                    editor(context, "word", InputType.TYPE_CLASS_TEXT).also {
                        it.tag = "rr-ignore"
                        marked = it
                    },
                )
            }
        val all = recorded("views-typing")
        val id = all.tagged("email")["id"]
        var mark = events.size
        onUi(screen) { email!!.setText("ada@example.com") }
        settle()
        // What was typed is an input event, with the masked value.
        assertEquals(mapOf("source" to 5, "id" to id, "text" to "***************", "isChecked" to false), since(mark).incremental(5).last())
        assertFalse(events.joinToString { it.toJson() }.contains("ada@"))

        // An ignored input is recorded, and changes to its value are not.
        mark = events.size
        onUi(screen) {
            quiet!!.setText("not sent")
            marked!!.setText("not sent either")
        }
        settle()
        assertEquals(emptyList<Any>(), since(mark).incremental(5))
        assertEquals("input", all.tagged("quiet")["type"])

        // The input the user types into has the focus.
        mark = events.size
        onUi(screen) { email!!.requestFocus() }
        settle()
        assertTrue(since(mark).incremental(2).any { it["id"] == id })
        assertReplayMatches("views-typing", unrecorded = setOf(all.tagged("quiet")["id"], all.tagged("word")["id"]))
    }

    @Test
    fun theValueSitsWhereTheViewPutsIt() {
        val text = InputType.TYPE_CLASS_TEXT
        showView { context ->
            fun wide(view: EditText) = view.also { it.layoutParams = ViewGroup.LayoutParams(px(200f), ViewGroup.LayoutParams.WRAP_CONTENT) }
            column(
                context,
                wide(editor(context, "start", text, "Start")),
                wide(editor(context, "middle", text, "Middle")).also { it.gravity = Gravity.CENTER },
                wide(editor(context, "end", text, "End")).also { it.textAlignment = View.TEXT_ALIGNMENT_VIEW_END },
                // The value of a number picker is in the middle of its editor.
                NumberPicker(context).named("picker").also {
                    it.minValue = 1
                    it.maxValue = 9
                    it.value = 4
                },
            )
        }
        val all = recorded("views-input-align", RecordOptions { maskAllInputs = false })

        fun side(name: String) = flatten(all.tagged(name)).first { it["type"] == "input" }.style()["textAlign"]
        assertNull(side("start"))
        assertEquals("center", side("middle"))
        assertEquals("right", side("end"))
        assertEquals("center", side("picker"))
    }

    @Test
    fun aSpinnerIsASelect() {
        var spinner: Spinner? = null
        val screen =
            showView { context ->
                column(
                    context,
                    Spinner(context).named("size").also {
                        it.adapter = ArrayAdapter(context, android.R.layout.simple_spinner_item, listOf("Small", "Medium", "Large"))
                        it.setSelection(1)
                        spinner = it
                    },
                )
            }
        val all = recorded("views-spinner", RecordOptions { maskAllInputs = false })
        // The arrow of its background is a small vector drawable in one color, recorded with its
        // pixels (feature spec 005, rule 16): the spinner is a view that holds it and the input.
        val spinnerView = all.tagged("size")
        assertEquals("view", spinnerView["type"])
        assertTrue(
            children(spinnerView).any { it["type"] == "image" && (it["src"] as? String)?.startsWith("data:image/png;base64,") == true },
        )
        val size = flatten(spinnerView).single { it["type"] == "input" }
        assertEquals("select", size["inputType"])
        assertEquals("Medium", size["value"])
        // The views of the item it shows are not recorded.
        assertEquals(emptyList<String>(), all.texts())

        // Choosing another item is an input event.
        val mark = events.size
        onUi(screen) { spinner!!.setSelection(2) }
        settle()
        assertEquals(mapOf("source" to 5, "id" to size["id"], "text" to "Large", "isChecked" to false), since(mark).incremental(5).last())
    }
}

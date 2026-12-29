package io.rrmobile.android.internal.widgets

import android.text.InputType
import android.text.method.PasswordTransformationMethod
import android.view.View
import android.view.inputmethod.EditorInfo
import android.widget.EditText
import io.rrmobile.android.InputKind
import io.rrmobile.android.internal.Wireframe
import io.rrmobile.android.internal.round1
import io.rrmobile.android.internal.text.textSide
import io.rrmobile.android.internal.views.ViewReading
import io.rrmobile.android.internal.views.ViewSlots
import io.rrmobile.android.internal.views.ViewTraits
import java.util.WeakHashMap

/** A text editor: an input with its kind and its value (feature spec 007, rules 21 and 22). */
internal class EditorWidget : Widget {
    /** The editors that were a password input once. Each stays one, also while the app shows what was typed. */
    private val passwords = WeakHashMap<View, Boolean>()
    private val keys = EditorKeys()

    override fun read(
        view: View,
        wireframe: Wireframe,
        reading: ViewReading,
    ): ViewParts? {
        if (view !is EditText) return null
        val parts = ViewParts()
        val type = view.inputType
        val kind = kind(view, type, reading.trait)

        // The input is the box the letters are typed in, inside the padding and the drawables
        // beside the text: the replay draws the value in that box. One line is as high as its
        // letters, where the view's gravity puts it, and several lines fill the room there is.
        var left = view.totalPaddingLeft.toFloat()
        var right = (view.width - view.totalPaddingRight).toFloat()
        var top = view.totalPaddingTop.toFloat()
        val layout = view.layout
        var bottom =
            if (kind != InputKind.Textarea &&
                layout != null
            ) {
                top + layout.height
            } else {
                (view.height - view.extendedPaddingBottom).toFloat()
            }
        if (right <= left || bottom <= top) {
            left = 0f
            top = 0f
            right = view.width.toFloat()
            bottom = view.height.toFloat()
        }
        val input = reading.part(view, ViewSlots.TEXT, Wireframe.TYPE_INPUT, left, top, right, bottom)
        // What was typed, not the dots a password field shows.
        input.value = view.text?.toString().orEmpty()
        val password = password(view, type)
        input.password = password
        input.inputKind = kind
        input.put("inputType", if (password) "password" else kind.key)
        if (!password && kind != InputKind.Select) {
            EditorKeys.keyboard(type)?.let { input.put("keyboard", it) }
            keys.enterKey(view, type)?.let { input.put("enterKey", it) }
        }
        input.mask = reading.inputMask(kind, password)
        input.ignored = reading.ignored
        input.focused = view.isFocused
        val style = LinkedHashMap<String, Any?>()
        reading.texts.style(view, view.currentTextColor, null, 0, style)
        // The side the value sits on in the box, as the view's gravity and alignment put it.
        if (layout != null) textSide(view, layout, 0)?.let { style["textAlign"] = it }
        if (style.isNotEmpty()) input.style = style

        // The hint and the drawables beside the text are the input's children, placed in its box.
        // Material's text field draws the hint itself, as its label, and the editor draws none
        // while still saying it has one: the label is recorded with the field (rule 30).
        if (view.text.isNullOrEmpty() && !view.hint.isNullOrEmpty() && reading.labelled !== view) {
            val hint = reading.part(view, ViewSlots.HINT, Wireframe.TYPE_TEXT, 0f, 0f, 0f, 0f)
            if (reading.texts.hint(view, hint)) {
                reading.box(view, hint)
                // A hint is a label: the keywords of the input's identifier are about its value.
                hint.mask = reading.textMask(keywords = false)
                input.add(hint)
            }
        }
        TextWidget.compound(view, reading)?.forEach(input::add)
        input.children?.let { children ->
            for (child in children) {
                child.x = round1(child.x - input.x)
                child.y = round1(child.y - input.y)
            }
        }
        parts.main = input
        return parts
    }

    /** The first row of the table in rule 22 that fits. */
    private fun kind(
        view: EditText,
        type: Int,
        traits: Int,
    ): InputKind {
        val kind = type and InputType.TYPE_MASK_CLASS
        val variation = type and InputType.TYPE_MASK_VARIATION
        return when {
            type == InputType.TYPE_NULL -> InputKind.Select

            kind == InputType.TYPE_CLASS_TEXT &&
                (
                    variation == InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS ||
                        variation == InputType.TYPE_TEXT_VARIATION_WEB_EMAIL_ADDRESS
                ) -> InputKind.Email

            kind == InputType.TYPE_CLASS_NUMBER -> InputKind.Number

            kind == InputType.TYPE_CLASS_PHONE -> InputKind.Tel

            kind == InputType.TYPE_CLASS_TEXT && variation == InputType.TYPE_TEXT_VARIATION_URI -> InputKind.Url

            view.imeOptions and EditorInfo.IME_MASK_ACTION == EditorInfo.IME_ACTION_SEARCH ||
                traits and ViewTraits.SEARCH != 0 -> InputKind.Search

            kind == InputType.TYPE_CLASS_TEXT && type and InputType.TYPE_TEXT_FLAG_MULTI_LINE != 0 -> InputKind.Textarea

            else -> InputKind.Text
        }
    }

    private fun password(
        view: EditText,
        type: Int,
    ): Boolean {
        val kind = type and InputType.TYPE_MASK_CLASS
        val variation = type and InputType.TYPE_MASK_VARIATION
        val now =
            when (kind) {
                InputType.TYPE_CLASS_TEXT -> {
                    variation == InputType.TYPE_TEXT_VARIATION_PASSWORD ||
                        variation == InputType.TYPE_TEXT_VARIATION_WEB_PASSWORD ||
                        variation == InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD
                }

                InputType.TYPE_CLASS_NUMBER -> {
                    variation == InputType.TYPE_NUMBER_VARIATION_PASSWORD
                }

                else -> {
                    false
                }
            } || view.transformationMethod is PasswordTransformationMethod
        if (now) {
            if (passwords[view] == null) passwords[view] = true
            return true
        }
        // An app can show a password by making the field a plain one. It is still a password.
        return passwords.isNotEmpty() && passwords[view] == true
    }
}

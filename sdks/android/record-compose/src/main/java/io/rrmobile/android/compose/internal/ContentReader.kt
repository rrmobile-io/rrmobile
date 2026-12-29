package io.rrmobile.android.compose.internal

import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.ImeOptions
import androidx.compose.ui.text.input.KeyboardType
import io.rrmobile.android.InputKind
import io.rrmobile.android.internal.Control
import io.rrmobile.android.internal.Reflection
import io.rrmobile.android.internal.Wireframe

/**
 * Tells what a Compose view is, where it is more than a container: an input, a control or an
 * image. Almost all of it comes from the view's semantics, which are public API. The keyboard
 * type of an input and the scaling of an image sit in private fields.
 */
internal class ContentReader(
    private val reflection: Reflection,
) {
    /** False once this Compose release turned out not to have the sensitive-data property. */
    private var sensitiveSupported = true

    /** True for a view the app marked with Compose's `isSensitiveData`. */
    fun sensitive(semantics: SemanticsConfiguration): Boolean {
        if (!sensitiveSupported) return false
        return try {
            semantics.getOrNull(SemanticsProperties.IsSensitiveData) == true
        } catch (_: LinkageError) {
            sensitiveSupported = false
            false
        }
    }

    fun controlOf(semantics: SemanticsConfiguration): Control? {
        val role = semantics.getOrNull(SemanticsProperties.Role)
        val toggle = semantics.getOrNull(SemanticsProperties.ToggleableState)
        if (toggle != null) {
            // A checkbox that is neither on nor off is recorded as not ticked.
            val on = toggle == ToggleableState.On
            if (role == Role.Checkbox) return Control(Wireframe.TYPE_CHECKBOX, checked = on)
            if (role == Role.Switch) return Control(Wireframe.TYPE_SWITCH, checked = on)
        }
        if (role == Role.RadioButton) {
            val selected = semantics.getOrNull(SemanticsProperties.Selected)
            if (selected != null) return Control(Wireframe.TYPE_RADIO, checked = selected)
        }
        val range = semantics.getOrNull(SemanticsProperties.ProgressBarRangeInfo) ?: return null
        val start = range.range.start
        val end = range.range.endInclusive
        if (semantics.contains(SemanticsActions.SetProgress)) {
            return Control(Wireframe.TYPE_SLIDER, value = round3(range.current), min = round3(start), max = round3(end))
        }
        // An indicator that shows no amount has no value.
        if (range == ProgressBarRangeInfo.Indeterminate || !(end > start)) return Control(Wireframe.TYPE_PROGRESS)
        return Control(Wireframe.TYPE_PROGRESS, value = round3(((range.current - start) / (end - start)).coerceIn(0f, 1f)))
    }

    /** Fills in the kind and the value of an input. */
    fun input(
        semantics: SemanticsConfiguration,
        modifiers: List<ModifierInfo>,
        wireframe: Wireframe,
    ) {
        // InputText is what was typed. EditableText is what is shown, which for a password is dots.
        wireframe.value = semantics.getOrNull(SemanticsProperties.InputText)?.text
            ?: semantics.getOrNull(SemanticsProperties.EditableText)?.text.orEmpty()

        var keyboard: KeyboardType? = null
        var keyboardNumber = -1
        var singleLine = false
        for (info in modifiers) {
            val modifier = info.modifier
            // The modifier is found by its fields, not by its class name: R8 renames the class,
            // and consumer-rules.pro keeps the field names.
            // A text field made from a value and a callback.
            val ime = reflection.get(modifier, "imeOptions") as? ImeOptions
            if (ime != null) {
                keyboard = ime.keyboardType
                singleLine = ime.singleLine
                break
            }
            // A text field made from a TextFieldState. KeyboardOptions belongs to Foundation,
            // which the recorder does not depend on, so its keyboard type is read as a number.
            val options = reflection.get(modifier, "keyboardOptions")
            if (options != null) {
                keyboardNumber = reflection.get(options, "keyboardType") as? Int ?: -1
                singleLine = reflection.get(modifier, "singleLine") as? Boolean ?: false
                break
            }
        }

        val password =
            semantics.contains(SemanticsProperties.Password) ||
                keyboard == KeyboardType.Password || keyboard == KeyboardType.NumberPassword ||
                keyboardNumber == KEYBOARD_PASSWORD || keyboardNumber == KEYBOARD_NUMBER_PASSWORD
        val kind =
            when {
                semantics.getOrNull(SemanticsProperties.Role) == Role.DropdownList -> InputKind.Select

                keyboard == KeyboardType.Email || keyboardNumber == KEYBOARD_EMAIL -> InputKind.Email

                keyboard == KeyboardType.Number || keyboard == KeyboardType.Decimal ||
                    keyboardNumber == KEYBOARD_NUMBER || keyboardNumber == KEYBOARD_DECIMAL -> InputKind.Number

                keyboard == KeyboardType.Phone || keyboardNumber == KEYBOARD_PHONE -> InputKind.Tel

                keyboard == KeyboardType.Uri || keyboardNumber == KEYBOARD_URI -> InputKind.Url

                semantics.getOrNull(SemanticsProperties.ImeAction) == ImeAction.Search -> InputKind.Search

                !singleLine -> InputKind.Textarea

                else -> InputKind.Text
            }
        wireframe.password = password
        wireframe.inputKind = kind
        wireframe.put("inputType", if (password) "password" else kind.key)
        if (!password && kind != InputKind.Select) {
            enterKey(semantics.getOrNull(SemanticsProperties.ImeAction), singleLine)?.let { wireframe.put("enterKey", it) }
        }
    }

    /** What the return key does, or null for a plain one (feature spec 017, rule 43). */
    private fun enterKey(
        action: ImeAction?,
        singleLine: Boolean,
    ): String? =
        when (action) {
            ImeAction.Done -> "done"

            ImeAction.Go -> "go"

            ImeAction.Next -> "next"

            ImeAction.Search -> "search"

            ImeAction.Send -> "send"

            // Compose asks for done in a field of one line, and for a new line in any other.
            ImeAction.Default -> if (singleLine) "done" else null

            else -> null
        }

    /** How an image fills its box. Null for the format's default, `contain`. */
    fun fit(painter: Any): String? =
        when (reflection.get(painter, "contentScale")) {
            ContentScale.Crop, ContentScale.FillWidth, ContentScale.FillHeight -> "cover"
            ContentScale.FillBounds -> "fill"
            else -> null
        }

    private companion object {
        // The numbers behind Compose's KeyboardType values. Checked against Compose UI 1.13.1.
        const val KEYBOARD_NUMBER = 3
        const val KEYBOARD_PHONE = 4
        const val KEYBOARD_URI = 5
        const val KEYBOARD_EMAIL = 6
        const val KEYBOARD_PASSWORD = 7
        const val KEYBOARD_NUMBER_PASSWORD = 8
        const val KEYBOARD_DECIMAL = 9
    }
}

package com.example.rrmobile.internal

import android.view.View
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
import com.example.rrmobile.InputKind

/** A checkbox, radio button, switch, slider or progress indicator, read from a view's semantics. */
internal class Control(
    val type: String,
    private val checked: Boolean? = null,
    private val value: Float? = null,
    private val min: Float? = null,
    private val max: Float? = null,
) {
    fun writeTo(wireframe: Wireframe) {
        checked?.let { wireframe.put("checked", it) }
        value?.let { wireframe.put("value", it) }
        min?.let { wireframe.put("min", it) }
        max?.let { wireframe.put("max", it) }
        if (type == Wireframe.TYPE_PROGRESS) {
            // Compose does not say which kind of indicator this is. A round one is as wide as it is high.
            val longer = maxOf(wireframe.width, wireframe.height)
            val round = longer > 0f && Math.abs(wireframe.width - wireframe.height) <= longer * 0.2f
            wireframe.put("shape", if (round) "circular" else "linear")
        }
    }
}

/**
 * Tells what a view is, where it is more than a container: an input, a control, an image or
 * content that has no structure. Almost all of it comes from the view's semantics, which are
 * public API. The keyboard type of an input and the scaling of an image sit in private fields.
 */
internal class ContentReader(private val reflection: Reflection) {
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
    fun input(semantics: SemanticsConfiguration, modifiers: List<ModifierInfo>, wireframe: Wireframe) {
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

        val password = semantics.contains(SemanticsProperties.Password) ||
            keyboard == KeyboardType.Password || keyboard == KeyboardType.NumberPassword ||
            keyboardNumber == KEYBOARD_PASSWORD || keyboardNumber == KEYBOARD_NUMBER_PASSWORD
        val kind = when {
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
    }

    /**
     * True when a drawing modifier holds the app's own drawing code, such as a chart drawn on a
     * `Canvas`. Material draws parts of its own components the same way, a divider and the
     * background of a text field among them, and those are not content. The only thing that
     * tells the two apart is the class the drawing code was compiled into, so in an app whose
     * classes were renamed nothing is taken for the app's drawing.
     */
    fun appDrawing(modifier: Any): Boolean {
        if (!namesIntact) return false
        val code = reflection.get(modifier, "onDraw") ?: reflection.get(modifier, "onBuildDrawCache") ?: return false
        return !code.javaClass.name.startsWith("androidx.compose.")
    }

    private val namesIntact = ComposeInternals.classNamesIntact()

    /** How an image fills its box. Null for the format's default, `contain`. */
    fun fit(painter: Any): String? = when (reflection.get(painter, "contentScale")) {
        ContentScale.Crop, ContentScale.FillWidth, ContentScale.FillHeight -> "cover"
        ContentScale.FillBounds -> "fill"
        else -> null
    }

    /**
     * The placeholder label for an Android view shown inside Compose. Android views are not
     * recorded in v1; the class name says what kind of content was there.
     */
    fun labelOf(view: View): String {
        var type: Class<*>? = view.javaClass
        while (type != null && type != View::class.java) {
            val name = type.name
            when {
                name == "android.webkit.WebView" -> return "web"
                name == "androidx.camera.view.PreviewView" -> return "camera"
                name.endsWith(".MapView") -> return "map"
                name == "android.view.SurfaceView" || name == "android.view.TextureView" ||
                    name == "android.widget.VideoView" || name.endsWith(".PlayerView") -> return "video"
            }
            type = type.superclass
        }
        return "view"
    }

    private fun round3(value: Float): Float = Math.round(value * 1000f) / 1000f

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

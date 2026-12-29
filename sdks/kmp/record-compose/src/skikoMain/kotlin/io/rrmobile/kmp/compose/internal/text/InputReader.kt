package io.rrmobile.kmp.compose.internal.text

import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextLayoutResult
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import io.rrmobile.kmp.InputKind
import io.rrmobile.kmp.compose.internal.ComposeInternals
import io.rrmobile.kmp.compose.internal.FieldKeyboard
import io.rrmobile.kmp.compose.internal.NodePrivacy
import io.rrmobile.kmp.compose.internal.ReadState
import io.rrmobile.kmp.internal.Inherited

/** What was typed in an input, the value and the type that are recorded for it, and its layout. */
internal class InputRead(
    val typed: TypedText,
    val value: String,
    val type: String,
    val layout: TextLayoutResult?,
    private val keys: InputKeys?,
) {
    /** Writes what an input wireframe says of its value into [props]. */
    fun into(props: MutableMap<String, Any?>) {
        props["inputType"] = type
        props["value"] = value
        if (typed.masked) props["masked"] = true
        keys?.keyboard?.let { props["keyboard"] = it }
        keys?.enterKey?.let { props["enterKey"] = it }
    }
}

/** Reads inputs, and finds the texts that repeat what was typed in one. */
internal class InputReader(
    private val state: ReadState,
) {
    private val tree get() = state.tree
    private val privacy get() = state.privacy

    /** The texts inside inputs that repeated what was typed when they were last read, by the node's key. */
    private val repeated = HashMap<Long, String>()

    /** False once a Compose release without the text fields' keyboard was met: it is then not asked again. */
    private var keyboardReadable = true

    /** Forgets the texts that left the screen. */
    fun end() {
        repeated.keys.retainAll(state.live)
    }

    /** Reads the input whose letters are [editable]. */
    fun read(
        semantics: SemanticsConfiguration,
        editable: AnnotatedString,
        modifiers: List<ModifierInfo>,
        nodes: List<Modifier.Node>?,
        node: NodePrivacy,
    ): InputRead {
        val whole = semantics.getOrNull(SemanticsProperties.InputText)?.text ?: editable.text
        // A field that shows one sign for every letter hides what was typed, also when it
        // does not say it is a password: it is one for the recording.
        val shown = editable.text
        val hidden = shown != whole && shown.length == whole.length && shown.isNotEmpty() && shown.all { it == shown[0] }
        val asked = keyboardOf(modifiers, nodes)
        val keyboard = asked?.type
        // A password keyboard makes a password input, whatever else the field says (specs/platforms/android.md, "Inputs", rule 2).
        val password =
            hidden || semantics.contains(SemanticsProperties.Password) ||
                keyboard == KeyboardType.Password || keyboard == KeyboardType.NumberPassword
        val layout = layoutOf(semantics)
        val kind = kindOf(semantics, keyboard, whole, layout)
        val (recorded, isMasked) = privacy.input(whole, kind, password, node.markers, node.identifier, node.sensitive, node.around)
        // A password and a dropdown say nothing of a keyboard (feature spec 017, rule 42).
        val keys =
            if (password || kind == InputKind.Select) {
                null
            } else {
                inputKeysOf(semantics.getOrNull(SemanticsProperties.ImeAction), asked?.platform)
            }
        val type = if (password) "password" else kind.key
        return InputRead(TypedText(whole, shown, isMasked, password), recorded, type, layout, keys)
    }

    /**
     * True for a text inside an input that repeats what was typed there, where the input's value is
     * masked. An unmask marker inside the input shows such a text, but never a password's.
     *
     * A text found to repeat the value stays so for as long as it is the same: a digit that was
     * deleted can be on the screen for a moment after the value has let go of it.
     */
    fun repeats(
        info: LayoutInfo,
        text: String,
        input: TypedText,
        node: NodePrivacy,
    ): Boolean {
        val masking = privacy.inherit(node.around, node.markers, node.identifier, node.sensitive)
        if (!input.masked || (masking == Inherited.Unmask && !input.password)) return false
        val key = info.semanticsId.toLong() shl 12
        val repeats = repeated[key] == text || input.isRepeatedBy(text)
        if (repeats) repeated[key] = text
        return repeats
    }

    /** The keyboard a text field asks for, or `null` where it asks for none or does not say. */
    private fun keyboardOf(
        modifiers: List<ModifierInfo>,
        nodes: List<Modifier.Node>?,
    ): FieldKeyboard? {
        if (!keyboardReadable || tree.limited) return null
        return try {
            var keyboard: FieldKeyboard? = null
            for ((index, modifier) in modifiers.withIndex()) {
                ComposeInternals.keyboard(modifier.modifier, nodes?.get(index))?.let { keyboard = it }
            }
            keyboard
        } catch (_: Throwable) {
            keyboardReadable = false
            null
        }
    }
}

/** The first row that fits, from the top of the table of specs/platforms/android.md, "Inputs". */
private fun kindOf(
    semantics: SemanticsConfiguration,
    keyboard: KeyboardType?,
    whole: String,
    layout: TextLayoutResult?,
): InputKind =
    when {
        semantics.getOrNull(SemanticsProperties.Role) == Role.DropdownList -> InputKind.Select
        keyboard == KeyboardType.Email -> InputKind.Email
        keyboard == KeyboardType.Number || keyboard == KeyboardType.Decimal -> InputKind.Number
        keyboard == KeyboardType.Phone -> InputKind.Tel
        keyboard == KeyboardType.Uri -> InputKind.Url
        semantics.getOrNull(SemanticsProperties.ImeAction) == ImeAction.Search -> InputKind.Search
        whole.contains('\n') || (layout?.lineCount ?: 1) > 1 -> InputKind.Textarea
        else -> InputKind.Text
    }

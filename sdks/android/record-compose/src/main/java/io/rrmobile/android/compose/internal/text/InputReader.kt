package io.rrmobile.android.compose.internal.text

import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import io.rrmobile.android.compose.internal.ContentReader
import io.rrmobile.android.compose.internal.Masking
import io.rrmobile.android.internal.Wireframe

/** Reads an input: its value, its kind, how it looks and whether it is masked. */
internal class InputReader(
    private val contents: ContentReader,
    private val texts: TextReader,
    private val masking: Masking,
) {
    /** Writes the input into [wireframe] and [style], and returns what was typed in it. */
    fun read(
        node: LayoutInfo,
        semantics: SemanticsConfiguration,
        modifiers: List<ModifierInfo>,
        marker: Int,
        scope: Int,
        wireframe: Wireframe,
        style: MutableMap<String, Any?>,
    ): TypedText {
        contents.input(semantics, modifiers, wireframe)
        texts.read(node, semantics, modifiers, wireframe, style, withLayout = false)
        wireframe.mask = masking.ofInput(wireframe, marker, scope)
        wireframe.focused = semantics.getOrNull(SemanticsProperties.Focused) == true
        return TypedText(
            wireframe.value.orEmpty(),
            semantics
                .getOrNull(SemanticsProperties.EditableText)
                ?.text
                .orEmpty(),
            wireframe.mask == Wireframe.MASK_ALWAYS,
            wireframe.password,
        )
    }
}

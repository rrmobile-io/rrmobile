package io.rrmobile.android.compose.internal.text

import androidx.compose.ui.layout.LayoutCoordinates
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.layout.ModifierInfo
import androidx.compose.ui.semantics.SemanticsConfiguration
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import io.rrmobile.android.compose.internal.ContentReader
import io.rrmobile.android.compose.internal.Letters
import io.rrmobile.android.compose.internal.Masking
import io.rrmobile.android.compose.internal.boxes.Placing
import io.rrmobile.android.compose.internal.boxes.outermost
import io.rrmobile.android.compose.internal.lettersOf
import io.rrmobile.android.internal.Wireframe

/** Reads an input: its value, its kind, how it looks, whether it is masked and where its letters are. */
internal class InputReader(
    private val contents: ContentReader,
    private val texts: TextReader,
    private val masking: Masking,
    private val placing: Placing,
) {
    /** The input with this [id], without its place: that is the box of its letters, or of the whole field. */
    fun read(
        id: Int,
        node: LayoutInfo,
        semantics: SemanticsConfiguration,
        modifiers: List<ModifierInfo>,
        marker: Int,
        scope: Int,
        identifier: String?,
    ): Field {
        val wireframe = Wireframe(id, Wireframe.TYPE_INPUT, 0f, 0f, 0f, 0f)
        wireframe.ownerIdentifier = identifier
        wireframe.source = node
        val style = LinkedHashMap<String, Any?>()
        contents.input(semantics, modifiers, wireframe)
        texts.read(node, semantics, modifiers, wireframe, style, withLayout = false)
        wireframe.mask = masking.ofInput(wireframe, marker, scope)
        wireframe.focused = semantics.getOrNull(SemanticsProperties.Focused) == true
        if (semantics.contains(SemanticsProperties.Disabled)) wireframe.put("disabled", true)
        val typed =
            TypedText(
                wireframe.value.orEmpty(),
                semantics
                    .getOrNull(SemanticsProperties.EditableText)
                    ?.text
                    .orEmpty(),
                wireframe.mask == Wireframe.MASK_ALWAYS,
                wireframe.password,
            )
        return Field(wireframe, style, typed, lettersOf(node, texts.layoutOf(semantics), wireframe.inputKind))
    }

    /** The input of [field] in the box of its [letters], in the place of the view that shows them. */
    fun place(
        field: Field,
        letters: Letters,
        parent: LayoutInfo?,
        frame: LayoutCoordinates?,
    ): Wireframe {
        val input = field.input
        placing.put(input, frame, outermost(letters.node, parent))
        letters.height?.let { input.height = minOf(input.height, placing.points(it)) }
        if (field.style.isNotEmpty()) input.style = LinkedHashMap(field.style)
        return input
    }
}

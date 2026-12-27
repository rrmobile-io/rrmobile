package io.rrmobile.android.compose.internal.text

import io.rrmobile.android.compose.internal.Letters
import io.rrmobile.android.compose.internal.round1
import io.rrmobile.android.internal.Wireframe

/**
 * A text field that is being read: the [input] with its value and its [style], what was [typed]
 * in it, and the view inside it that shows its [letters], where one does.
 */
internal class Field(
    val input: Wireframe,
    val style: Map<String, Any?>,
    val typed: TypedText,
    val letters: Letters?,
) {
    /**
     * The field as it is recorded, once [view], the view around the input, holds everything in the
     * field. A field with nothing but its letters is the input alone.
     */
    fun within(view: Wireframe): Wireframe {
        val alone = view.children?.singleOrNull() === input && view.style == null && view.props == null
        if (!alone) return view
        input.x = round1(input.x + view.x)
        input.y = round1(input.y + view.y)
        input.identifier = view.identifier
        return input
    }
}

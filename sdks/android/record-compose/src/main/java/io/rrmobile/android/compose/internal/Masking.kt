package io.rrmobile.android.compose.internal

import androidx.compose.ui.semantics.SemanticsConfiguration
import io.rrmobile.android.compose.MarkerElement
import io.rrmobile.android.internal.PrivacyRules
import io.rrmobile.android.internal.Wireframe

/** Decides what a view says about masking. */
internal class Masking(
    private val rules: PrivacyRules,
    private val contents: ContentReader,
) {
    /** What a view says about masking by its [marker], by the [flags] of its identifier and by its semantics. */
    fun own(
        marker: Int,
        flags: Int,
        semantics: SemanticsConfiguration?,
    ): Int =
        when {
            marker and MarkerElement.MASK != 0 -> Wireframe.MASK_ALWAYS
            marker and MarkerElement.UNMASK != 0 -> Wireframe.MASK_NEVER
            flags and PrivacyRules.MASK != 0 || (semantics != null && contents.sensitive(semantics)) -> Wireframe.MASK_ALWAYS
            else -> Wireframe.MASK_DEFAULT
        }

    /** [scope] is what holds for the text: its own word, or that of the views around it. */
    fun ofText(
        flags: Int,
        scope: Int,
    ): Int =
        when {
            scope != Wireframe.MASK_DEFAULT -> scope
            flags and PrivacyRules.KEYWORD != 0 -> Wireframe.MASK_ALWAYS
            else -> Wireframe.MASK_DEFAULT
        }

    /** [wireframe] is the input, with its kind already read. */
    fun ofInput(
        wireframe: Wireframe,
        marker: Int,
        scope: Int,
    ): Int =
        when {
            // Only an unmask marker on the password input itself unmasks it.
            wireframe.password -> {
                if (marker and (MarkerElement.MASK or MarkerElement.UNMASK) ==
                    MarkerElement.UNMASK
                ) {
                    Wireframe.MASK_NEVER
                } else {
                    Wireframe.MASK_ALWAYS
                }
            }

            scope != Wireframe.MASK_DEFAULT -> {
                scope
            }

            rules.masksInput(wireframe.inputKind) -> {
                Wireframe.MASK_ALWAYS
            }

            else -> {
                Wireframe.MASK_NEVER
            }
        }
}

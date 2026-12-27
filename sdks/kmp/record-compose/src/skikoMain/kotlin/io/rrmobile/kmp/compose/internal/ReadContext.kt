package io.rrmobile.kmp.compose.internal

import io.rrmobile.kmp.compose.internal.text.Field
import io.rrmobile.kmp.compose.internal.text.TypedText
import io.rrmobile.kmp.internal.Inherited

/**
 * What holds for a node because of the nodes around it.
 *
 * [ignored] is an ignore marker around the node: it reaches a native view, which the platform's
 * SDK reads. [input] is what was typed in the input around the node, and [field] the text field
 * around it. [insideProgress] is true inside a progress indicator.
 */
internal class ReadContext(
    val masking: Inherited,
    val insideControl: Boolean,
    val ignored: Boolean = false,
    val input: TypedText? = null,
    val insideProgress: Boolean = false,
    val field: Field? = null,
)

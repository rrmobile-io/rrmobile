package io.rrmobile.kmp.compose.internal.text

import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.PlatformImeOptions

/**
 * What the phone's keyboard looks like for an input, where the input's kind does not say it
 * (feature spec 017, rules 39, 40 and 45).
 */
internal class InputKeys(
    val keyboard: String?,
    val enterKey: String?,
)

/** The keys of an input with this [action], or `null` on a target whose keyboard is not recorded. */
internal expect fun inputKeysOf(
    action: ImeAction?,
    platform: PlatformImeOptions?,
): InputKeys?

package io.rrmobile.kmp.compose.internal.text

import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.PlatformImeOptions

internal actual fun inputKeysOf(
    action: ImeAction?,
    platform: PlatformImeOptions?,
): InputKeys? = null

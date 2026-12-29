@file:OptIn(ExperimentalComposeUiApi::class)

package io.rrmobile.kmp.compose.internal.text

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.PlatformImeOptions
import androidx.compose.ui.text.input.keyboardType
import androidx.compose.ui.text.input.returnKeyType
import platform.UIKit.UIKeyboardTypeNamePhonePad
import platform.UIKit.UIKeyboardTypeNumbersAndPunctuation
import platform.UIKit.UIKeyboardTypeWebSearch
import platform.UIKit.UIReturnKeyType

/** What an app sets for iOS only comes before Compose's own action, as in Compose. */
internal actual fun inputKeysOf(
    action: ImeAction?,
    platform: PlatformImeOptions?,
): InputKeys? {
    // Of the keyboard types that Compose has itself, the input's kind says all.
    val keyboard =
        when (platform?.keyboardType) {
            UIKeyboardTypeNumbersAndPunctuation -> "numbers-and-signs"
            UIKeyboardTypeNamePhonePad -> "text"
            UIKeyboardTypeWebSearch -> "web-search"
            else -> null
        }
    val returnKey = platform?.returnKeyType
    return InputKeys(keyboard, if (returnKey != null) enterKeyOf(returnKey) else enterKeyOf(action))
}

/** What the return key does that Compose asks iOS for. `null` for a plain one. */
private fun enterKeyOf(action: ImeAction?): String? =
    when (action) {
        ImeAction.Done -> "done"
        ImeAction.Go -> "go"
        ImeAction.Next -> "next"
        ImeAction.Search -> "search"
        ImeAction.Send -> "send"
        else -> null
    }

private fun enterKeyOf(key: UIReturnKeyType): String? =
    when (key) {
        UIReturnKeyType.UIReturnKeyDone -> "done"

        UIReturnKeyType.UIReturnKeyGo -> "go"

        UIReturnKeyType.UIReturnKeySend -> "send"

        UIReturnKeyType.UIReturnKeyNext -> "next"

        UIReturnKeyType.UIReturnKeyJoin -> "join"

        UIReturnKeyType.UIReturnKeyRoute -> "route"

        UIReturnKeyType.UIReturnKeyContinue -> "continue"

        UIReturnKeyType.UIReturnKeySearch,
        UIReturnKeyType.UIReturnKeyGoogle,
        UIReturnKeyType.UIReturnKeyYahoo,
        -> "search"

        else -> null
    }

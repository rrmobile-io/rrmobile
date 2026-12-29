@file:OptIn(ExperimentalComposeUiApi::class)

package io.rrmobile.kmp.compose.internal.text

import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.PlatformImeOptions
import platform.UIKit.UIKeyboardTypeNumberPad
import platform.UIKit.UIKeyboardTypeNumbersAndPunctuation
import platform.UIKit.UIKeyboardTypeWebSearch
import platform.UIKit.UIReturnKeyType
import kotlin.test.Test
import kotlin.test.assertEquals

/** Feature spec 017, rule 45. */
class InputKeysTest {
    private fun keys(
        action: ImeAction?,
        platform: PlatformImeOptions? = null,
    ) = inputKeysOf(action, platform)?.let { it.keyboard to it.enterKey }

    @Test
    fun theReturnKeyIsTheActionOfTheField() {
        val actions = listOf(ImeAction.Done, ImeAction.Go, ImeAction.Next, ImeAction.Search, ImeAction.Send)
        assertEquals(listOf("done", "go", "next", "search", "send"), actions.map { keys(it)?.second })
    }

    @Test
    fun aFieldThatAsksForNothingHasAPlainReturnKey() {
        val actions = listOf(ImeAction.Default, ImeAction.None, ImeAction.Previous, ImeAction.Unspecified, null)
        assertEquals(actions.map { null to null }, actions.map { keys(it) })
    }

    @Test
    fun whatTheAppSetsForIosOnlyComesFirst() {
        val join = PlatformImeOptions { returnKeyType(UIReturnKeyType.UIReturnKeyJoin) }
        assertEquals(null to "join", keys(ImeAction.Done, join))
        val plain = PlatformImeOptions { returnKeyType(UIReturnKeyType.UIReturnKeyDefault) }
        assertEquals(null to null, keys(ImeAction.Done, plain))
        val signs = PlatformImeOptions { keyboardType(UIKeyboardTypeNumbersAndPunctuation) }
        assertEquals("numbers-and-signs" to "next", keys(ImeAction.Next, signs))
        assertEquals("web-search" to null, keys(null, PlatformImeOptions { keyboardType(UIKeyboardTypeWebSearch) }))
        assertEquals(null to null, keys(null, PlatformImeOptions { keyboardType(UIKeyboardTypeNumberPad) }))
    }
}

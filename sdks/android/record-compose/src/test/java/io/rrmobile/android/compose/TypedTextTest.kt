package io.rrmobile.android.compose

import io.rrmobile.android.compose.internal.text.TypedText
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Which texts inside a field repeat what was typed in it (specs/platforms/android.md, "Inputs", rule 5). */
class TypedTextTest {
    private fun repeats(
        typed: String,
        text: String,
        shown: String = typed,
    ) = TypedText(typed, shown, masked = true, password = false).isRepeatedBy(text)

    @Test
    fun theValueOrAPartOfIt() {
        for (text in listOf("48213", "4", "213", " 48 ", "8213\n")) assertTrue(text, repeats("48213", text))
        assertTrue(repeats("Ada Lovelace", "LOVELACE"))
        assertTrue(repeats("a-b!", "!"))
        // As the field shows it, and not only as it was typed.
        assertTrue(repeats("1234", "/3", shown = "12/34"))
    }

    @Test
    fun theValueAmongOtherWords() {
        assertTrue(repeats("48", "Age: 48."))
        assertTrue(repeats("25", "$25.00"))
        assertTrue(repeats("ada", "Hello, Ada!"))
        assertFalse(repeats("a", "Name"))
        assertFalse(repeats("4", "24 hours"))
    }

    @Test
    fun theValueWithOtherSignsInIt() {
        assertTrue(repeats("1234", "12/34"))
        assertTrue(repeats("250", "2.50"))
        assertTrue(repeats("4155550100", "+1 (415) 555-0100"))
        assertTrue(repeats("2573", "$2,573.00"))
        // A short value inside a longer text is chance.
        assertFalse(repeats("100", "$1,000"))
    }

    @Test
    fun whatTheAppWrote() {
        for (label in listOf("Amount", "USD", ".00", "-", "", " ")) assertFalse(label, repeats("1000", label))
        for (label in listOf("Your name", "", " ")) assertFalse(label, repeats("", label))
        assertFalse(repeats("  ", "Two words"))
    }
}

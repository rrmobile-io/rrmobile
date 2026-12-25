package io.rrmobile.android.compose.internal.text

/**
 * What was typed in the input that is being read, for finding the texts inside it that repeat it
 * (specs/platforms/android.md, "Inputs", rule 5). [typed] is the value and [shown] the value as the
 * field shows it. [masked] is whether the input's value is masked, and [password] whether it is a
 * password.
 */
internal class TypedText(
    typed: String,
    shown: String,
    val masked: Boolean,
    val password: Boolean,
) {
    private val values = listOf(typed, shown).filter { it.isNotBlank() }.distinct()
    private val signs by lazy(LazyThreadSafetyMode.NONE) { values.map(::signsOf).filter { it.isNotEmpty() }.distinct() }

    /**
     * True when [text] is the value or a part of it, holds the value as words of its own, or holds
     * the letters and digits of the value with other signs among them. Capitals make no difference.
     */
    fun isRepeatedBy(text: String): Boolean {
        val part = text.trim()
        if (part.isEmpty()) return false
        return values.any { it.contains(part, ignoreCase = true) || holdsWords(part, it.trim()) } || holdsSigns(signsOf(part))
    }

    /** A short value is in many words by chance: the letter "a" is in the label "Name". */
    private fun holdsSigns(own: String): Boolean = signs.any { it == own || (it.length >= LONG && own.contains(it)) }

    private fun holdsWords(
        text: String,
        value: String,
    ): Boolean {
        var at = text.indexOf(value, ignoreCase = true)
        while (at >= 0) {
            val end = at + value.length
            val startsAWord = at == 0 || !text[at - 1].isLetterOrDigit() || !value.first().isLetterOrDigit()
            val endsAWord = end == text.length || !text[end].isLetterOrDigit() || !value.last().isLetterOrDigit()
            if (startsAWord && endsAWord) return true
            at = text.indexOf(value, at + 1, ignoreCase = true)
        }
        return false
    }

    private fun signsOf(text: String): String = text.filter { it.isLetterOrDigit() }.lowercase()

    private companion object {
        /** How many letters and digits a value has when finding them inside a longer text is no chance. */
        const val LONG = 4
    }
}

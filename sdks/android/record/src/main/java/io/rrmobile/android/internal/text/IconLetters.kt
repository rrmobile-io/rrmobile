package io.rrmobile.android.internal.text

/**
 * The letters of an icon font: the characters of Unicode's three private use areas, which have
 * no meaning of their own and no shape in any font but the app's (feature spec 007, rule 44).
 */
internal object IconLetters {
    /** True when [text] has letters and every one is a private use character. */
    fun only(text: CharSequence): Boolean {
        if (text.isEmpty()) return false
        var index = 0
        while (index < text.length) {
            val point = Character.codePointAt(text, index)
            if (!(point in 0xE000..0xF8FF || point in 0xF0000..0xFFFFD || point in 0x100000..0x10FFFD)) return false
            index += Character.charCount(point)
        }
        return true
    }
}

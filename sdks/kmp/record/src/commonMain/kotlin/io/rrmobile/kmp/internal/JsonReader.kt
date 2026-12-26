package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi

/**
 * Reads JSON text as maps, lists, strings, numbers, booleans and null. Common Kotlin has no reader of
 * its own, and a library for one small text would be one more in every app. It throws when the text is
 * no JSON.
 */
@RRMobileInternalApi
public fun readJson(text: String): Any? = JsonReader(text).read()

/** It asks for no character after the last one: on the web that could stop the app, and not only throw. */
private class JsonReader(
    private val text: String,
) {
    private var at = 0

    fun read(): Any? {
        val value = value(0)
        check(text.drop(at).all { it in WHITE_SPACE }) { "Something follows" }
        return value
    }

    private fun value(depth: Int): Any? {
        check(depth <= DEEPEST) { "Nested too deep" }
        return when (peek()) {
            '{' -> map(depth)
            '[' -> ArrayList<Any?>().also { items(']') { it.add(value(depth + 1)) } }
            '"' -> string()
            't' -> word("true", true)
            'f' -> word("false", false)
            'n' -> word("null", null)
            else -> number()
        }
    }

    private fun map(depth: Int): Map<String, Any?> {
        val out = LinkedHashMap<String, Any?>()
        items('}') {
            check(peek() == '"') { "A name is missing" }
            val name = string()
            check(peek() == ':') { "A colon is missing" }
            at++
            out[name] = value(depth + 1)
        }
        return out
    }

    /** Reads what stands between two brackets, with commas between the items. */
    private fun items(
        end: Char,
        item: () -> Unit,
    ) {
        at++
        if (peek() == end) {
            at++
            return
        }
        while (true) {
            item()
            val next = peek()
            at++
            if (next == end) return
            check(next == ',') { "A comma is missing" }
        }
    }

    private fun string(): String {
        at++
        val out = StringBuilder()
        while (char() != '"') {
            val char = char()
            at++
            check(char >= ' ') { "A line ends in a string" }
            out.append(if (char == '\\') escaped() else char)
        }
        at++
        return out.toString()
    }

    private fun escaped(): Char {
        val char = char()
        at++
        return when (char) {
            '"', '\\', '/' -> char
            'b' -> '\b'
            'f' -> '\u000C'
            'n' -> '\n'
            'r' -> '\r'
            't' -> '\t'
            'u' -> code()
            else -> error("Not an escape")
        }
    }

    private fun code(): Char {
        val digits = text.drop(at).take(CODE_LENGTH)
        check(digits.length == CODE_LENGTH && digits.all { it in '0'..'9' || it in 'a'..'f' || it in 'A'..'F' }) { "Not a code" }
        at += CODE_LENGTH
        return digits.toInt(HEX).toChar()
    }

    private fun word(
        word: String,
        value: Boolean?,
    ): Boolean? {
        check(text.startsWith(word, at)) { "Not a word of JSON" }
        at += word.length
        return value
    }

    private fun number(): Double {
        val found = checkNotNull(NUMBER.matchAt(text, at)) { "Not JSON" }
        at = found.range.last + 1
        return found.value.toDouble()
    }

    /** The next character that is no white space. It throws at the end of the text. */
    private fun peek(): Char {
        while (char() in WHITE_SPACE) at++
        return char()
    }

    private fun char(): Char {
        check(at < text.length) { "The text ends too early" }
        return text[at]
    }

    companion object {
        /** Deeper than any settings, and far from what fills the stack. */
        private const val DEEPEST = 100
        private const val CODE_LENGTH = 4
        private const val HEX = 16
        private const val WHITE_SPACE = " \t\r\n"
        private val NUMBER = Regex("""-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?""")
    }
}

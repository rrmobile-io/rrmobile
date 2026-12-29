package io.rrmobile.android.internal

/** Writes maps, lists, strings, numbers and booleans as JSON, and reads them. No dependency, so it also runs in plain JVM tests. */
internal object Json {
    fun write(value: Any?): String = StringBuilder().also { append(it, value) }.toString()

    /**
     * Reads one JSON value: objects become [LinkedHashMap]s in their own key order, arrays
     * [ArrayList]s, whole numbers [Long]s and other numbers [Double]s. Throws
     * [IllegalArgumentException] for text that is not JSON.
     */
    fun read(text: String): Any? {
        val reader = Reader(text)
        val value = reader.value()
        reader.space()
        if (reader.at < text.length) reader.fail("text after the value")
        return value
    }

    private class Reader(
        private val text: String,
    ) {
        var at = 0

        fun fail(what: String): Nothing = throw IllegalArgumentException("Invalid JSON at $at: $what")

        fun space() {
            while (at < text.length && isSpace(text[at])) at++
        }

        private fun isSpace(c: Char) = c == ' ' || c == '\n' || c == '\r' || c == '\t'

        /** What only a number with a fraction or an exponent has. */
        private fun isPartOfFraction(c: Char) = c == '.' || c == 'e' || c == 'E' || c == '+' || c == '-'

        fun value(): Any? {
            space()
            if (at >= text.length) fail("end of text")
            return when (text[at]) {
                '{' -> obj()
                '[' -> array()
                '"' -> string()
                't' -> word("true", true)
                'f' -> word("false", false)
                'n' -> word("null", null)
                else -> number()
            }
        }

        private fun word(
            word: String,
            value: Any?,
        ): Any? {
            if (!text.startsWith(word, at)) fail("unknown word")
            at += word.length
            return value
        }

        private fun obj(): Map<String, Any?> {
            val map = LinkedHashMap<String, Any?>()
            at++
            space()
            if (at < text.length && text[at] == '}') {
                at++
                return map
            }
            while (true) {
                space()
                if (at >= text.length || text[at] != '"') fail("a key")
                val key = string()
                space()
                if (at >= text.length || text[at] != ':') fail("a colon")
                at++
                map[key] = value()
                space()
                if (at >= text.length) fail("end of text")
                when (text[at++]) {
                    ',' -> continue
                    '}' -> return map
                    else -> fail("a comma or the end of an object")
                }
            }
        }

        private fun array(): List<Any?> {
            val list = ArrayList<Any?>()
            at++
            space()
            if (at < text.length && text[at] == ']') {
                at++
                return list
            }
            while (true) {
                list.add(value())
                space()
                if (at >= text.length) fail("end of text")
                when (text[at++]) {
                    ',' -> continue
                    ']' -> return list
                    else -> fail("a comma or the end of an array")
                }
            }
        }

        private fun string(): String {
            at++
            val out = StringBuilder()
            while (true) {
                if (at >= text.length) fail("end of text in a string")
                val c = text[at++]
                when {
                    c == '"' -> {
                        return out.toString()
                    }

                    c == '\\' -> {
                        if (at >= text.length) fail("end of text in a string")
                        when (val escaped = text[at++]) {
                            '"', '\\', '/' -> {
                                out.append(escaped)
                            }

                            'b' -> {
                                out.append('\b')
                            }

                            'f' -> {
                                out.append('\u000C')
                            }

                            'n' -> {
                                out.append('\n')
                            }

                            'r' -> {
                                out.append('\r')
                            }

                            't' -> {
                                out.append('\t')
                            }

                            'u' -> {
                                if (at + 4 > text.length) fail("a short \\u escape")
                                out.append(text.substring(at, at + 4).toIntOrNull(16)?.toChar() ?: fail("a bad \\u escape"))
                                at += 4
                            }

                            else -> {
                                fail("an unknown escape")
                            }
                        }
                    }

                    else -> {
                        out.append(c)
                    }
                }
            }
        }

        private fun number(): Any {
            val start = at
            if (at < text.length && text[at] == '-') at++
            var whole = true
            while (at < text.length) {
                val c = text[at]
                if (c in '0'..'9') {
                    at++
                } else if (isPartOfFraction(c)) {
                    whole = false
                    at++
                } else {
                    break
                }
            }
            val literal = text.substring(start, at)
            if (literal.isEmpty() || literal == "-") fail("a value")
            if (whole) literal.toLongOrNull()?.let { return it }
            return literal.toDoubleOrNull() ?: fail("a bad number")
        }
    }

    private fun append(
        out: StringBuilder,
        value: Any?,
    ) {
        when (value) {
            null -> {
                out.append("null")
            }

            is String -> {
                quote(out, value)
            }

            is Boolean -> {
                out.append(value)
            }

            is Int, is Long, is Short, is Byte -> {
                out.append(value)
            }

            is Float -> {
                number(out, value.toDouble(), value.toString())
            }

            is Double -> {
                number(out, value, value.toString())
            }

            is Map<*, *> -> {
                out.append('{')
                var first = true
                for ((key, item) in value) {
                    if (!first) out.append(',')
                    first = false
                    quote(out, key.toString())
                    out.append(':')
                    append(out, item)
                }
                out.append('}')
            }

            is Iterable<*> -> {
                out.append('[')
                var first = true
                for (item in value) {
                    if (!first) out.append(',')
                    first = false
                    append(out, item)
                }
                out.append(']')
            }

            else -> {
                quote(out, value.toString())
            }
        }
    }

    /** A whole number is written without a fraction; JSON has no NaN or infinity, so those become 0. */
    private fun number(
        out: StringBuilder,
        value: Double,
        shortest: String,
    ) {
        when {
            value.isNaN() || value.isInfinite() -> out.append('0')
            value == Math.rint(value) && Math.abs(value) < 1e15 -> out.append(value.toLong())
            else -> out.append(shortest)
        }
    }

    private fun quote(
        out: StringBuilder,
        text: String,
    ) {
        out.append('"')
        for (c in text) {
            when (c) {
                '"' -> out.append("\\\"")
                '\\' -> out.append("\\\\")
                '\n' -> out.append("\\n")
                '\r' -> out.append("\\r")
                '\t' -> out.append("\\t")
                '\b' -> out.append("\\b")
                '\u000C' -> out.append("\\f")
                else -> if (c < ' ') out.append(String.format("\\u%04x", c.code)) else out.append(c)
            }
        }
        out.append('"')
    }
}

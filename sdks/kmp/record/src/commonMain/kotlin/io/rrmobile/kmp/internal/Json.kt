package io.rrmobile.kmp.internal

/** Writes the maps, lists, strings, numbers and booleans of an event as JSON. */
internal object Json {
    fun write(value: Any?): String = StringBuilder().also { append(it, value) }.toString()

    private fun append(
        out: StringBuilder,
        value: Any?,
    ) {
        when (value) {
            null -> {
                out.append("null")
            }

            is String -> {
                string(out, value)
            }

            is Boolean -> {
                out.append(if (value) "true" else "false")
            }

            is Int, is Long, is Short, is Byte -> {
                out.append(value.toString())
            }

            is Number -> {
                number(out, value.toDouble())
            }

            is Map<*, *> -> {
                out.append('{')
                var first = true
                for ((key, item) in value) {
                    if (!first) out.append(',')
                    first = false
                    string(out, key.toString())
                    out.append(':')
                    append(out, item)
                }
                out.append('}')
            }

            is Iterable<*> -> {
                list(out, value)
            }

            is Array<*> -> {
                append(out, value.asList())
            }

            else -> {
                string(out, value.toString())
            }
        }
    }

    private fun list(
        out: StringBuilder,
        items: Iterable<*>,
    ) {
        out.append('[')
        var first = true
        for (item in items) {
            if (!first) out.append(',')
            first = false
            append(out, item)
        }
        out.append(']')
    }

    /** JSON has no NaN and no infinity: they are written as 0. A whole number has no fraction. */
    private fun number(
        out: StringBuilder,
        value: Double,
    ) {
        if (value.isNaN() || value.isInfinite()) {
            out.append('0')
        } else if (value == kotlin.math.floor(value) && kotlin.math.abs(value) < 1e15) {
            out.append(value.toLong().toString())
        } else {
            out.append(value.toString())
        }
    }

    private fun string(
        out: StringBuilder,
        value: String,
    ) {
        out.append('"')
        for (char in value) {
            when (char) {
                '"' -> {
                    out.append("\\\"")
                }

                '\\' -> {
                    out.append("\\\\")
                }

                '\n' -> {
                    out.append("\\n")
                }

                '\r' -> {
                    out.append("\\r")
                }

                '\t' -> {
                    out.append("\\t")
                }

                '\b' -> {
                    out.append("\\b")
                }

                '\u000C' -> {
                    out.append("\\f")
                }

                else -> {
                    if (char < ' ' || char == ' ' || char == ' ') {
                        out.append("\\u").append(char.code.toString(16).padStart(4, '0'))
                    } else {
                        out.append(char)
                    }
                }
            }
        }
        out.append('"')
    }
}

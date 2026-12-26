package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonNull
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.Json as Parser

/** Deeper than any settings, and far from what fills the stack. */
private const val DEEPEST = 100
private val NUMBER = Regex("""-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?""")

/** JSON text as maps, lists, strings, numbers, booleans and null. It throws when the text is no JSON. */
@RRMobileInternalApi
public fun readJson(text: String): Any? {
    // The parser fills the stack with lists in lists, which on iOS stops the app and does not throw.
    require(depth(text) <= DEEPEST) { "Nested too deep" }
    return plain(Parser.parseToJsonElement(text))
}

/** How many maps and lists are open at once, at most. A bracket in a string opens none. */
private fun depth(text: String): Int {
    var open = 0
    var most = 0
    var inString = false
    var escaped = false
    for (char in text) {
        when {
            escaped -> escaped = false
            inString && char == '\\' -> escaped = true
            char == '"' -> inString = !inString
            inString -> Unit
            char == '{' || char == '[' -> most = maxOf(most, ++open)
            char == '}' || char == ']' -> open--
        }
    }
    return most
}

private fun plain(element: JsonElement): Any? =
    when (element) {
        is JsonObject -> element.mapValues { plain(it.value) }
        is JsonArray -> element.map(::plain)
        is JsonNull -> null
        is JsonPrimitive -> if (element.isString) element.content else word(element.content)
    }

/** What stands without quotes. The parser takes any word there, and JSON knows only these. */
private fun word(text: String): Any =
    when (text) {
        "true" -> {
            true
        }

        "false" -> {
            false
        }

        else -> {
            require(NUMBER.matches(text)) { "Not JSON" }
            text.toDouble()
        }
    }

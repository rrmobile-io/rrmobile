package io.rrmobile.reactnative.record

import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONTokener

/**
 * Reads the JSON that JavaScript sends as the values the Android SDK takes: maps with string
 * keys, lists, strings, numbers, booleans and null.
 */
object JsonValues {
    /** The value of [json], which may be any JSON value. Throws when it is not JSON. */
    fun parse(json: String): Any? = from(JSONTokener(json).nextValue())

    /** The object [json] as a map. Throws when it is not a JSON object. */
    fun parseObject(json: String): Map<String, Any?> = map(JSONObject(json))

    /** [value], as org.json read it, as plain Kotlin values. */
    fun from(value: Any?): Any? =
        when (value) {
            null, JSONObject.NULL -> null
            is JSONObject -> map(value)
            is JSONArray -> List(value.length()) { from(value.opt(it)) }
            else -> value
        }

    fun map(value: JSONObject): Map<String, Any?> {
        val out = LinkedHashMap<String, Any?>()
        val keys = value.keys()
        while (keys.hasNext()) {
            val key = keys.next()
            out[key] = from(value.opt(key))
        }
        return out
    }
}

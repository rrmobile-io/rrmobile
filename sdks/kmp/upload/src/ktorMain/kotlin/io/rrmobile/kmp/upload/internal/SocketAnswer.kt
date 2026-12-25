package io.rrmobile.kmp.upload.internal

/** A backend's message that is longer than this is not looked at. */
private const val MOST_MESSAGE = 65_536

/**
 * True for a JSON message with `"type": "error"`, or with `"type": "upstream-result"` and
 * no true `ok` (specs/api/uploader.md, "WebSocket", rule 5). The message is the backend's
 * own and small, so its top level is read here and no JSON library is needed.
 */
internal fun refuses(text: String): Boolean {
    if (text.length > MOST_MESSAGE) return false
    val fields = topLevel(text) ?: return false
    return when (fields["type"]) {
        "\"error\"" -> true
        "\"upstream-result\"" -> fields["ok"] != "true"
        else -> false
    }
}

/** The names of a JSON object's own fields with their values as written, or null when [text] is no object. */
private fun topLevel(text: String): Map<String, String>? {
    val s = text.trim()
    if (s.length < 2 || s.first() != '{' || s.last() != '}') return null
    val fields = LinkedHashMap<String, String>()
    var i = 1
    var depth = 0
    var start = 1
    var name: String? = null

    fun end(at: Int) {
        val piece = s.substring(start, at).trim()
        val key = name
        if (key != null) fields[key] = piece
        name = null
    }
    while (i < s.length - 1) {
        val c = s[i]
        when {
            c == '"' -> {
                val from = i
                i++
                while (i < s.length - 1 && s[i] != '"') i += if (s[i] == '\\') 2 else 1
                if (i >= s.length - 1) return null
                // A string right at the start of a field is its name, once a colon follows.
                if (depth == 0 && name == null && s.substring(start, from).isBlank()) {
                    var j = i + 1
                    while (j < s.length - 1 && s[j].isWhitespace()) j++
                    if (j < s.length - 1 && s[j] == ':') {
                        name = s.substring(from + 1, i)
                        i = j
                        start = j + 1
                    }
                }
            }

            c == '{' || c == '[' -> {
                depth++
            }

            c == '}' || c == ']' -> {
                depth--
            }

            c == ',' && depth == 0 -> {
                end(i)
                start = i + 1
            }
        }
        if (depth < 0) return null
        i++
    }
    end(s.length - 1)
    return fields
}

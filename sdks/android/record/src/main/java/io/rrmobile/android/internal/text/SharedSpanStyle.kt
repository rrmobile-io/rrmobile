package io.rrmobile.android.internal.text

/**
 * Moves what every letter of a text shares from its spans to its style. React Native gives each
 * piece of a text its color, its size and its font in spans of its own, also where the whole text
 * has one (feature spec 010, rule 5): a key that each span has with the same value, where the
 * spans cover the text without a gap, is the text's style. A background is not, since it colors
 * the letters and not the text's box. A span left with no style and no link is dropped.
 */
internal object SharedSpanStyle {
    fun hoist(
        spans: List<Map<String, Any?>>?,
        length: Int,
        style: MutableMap<String, Any?>,
    ): List<Map<String, Any?>>? {
        if (spans.isNullOrEmpty() || length <= 0 || !coverAll(spans, length)) return spans
        @Suppress("UNCHECKED_CAST")
        val first = spans[0]["style"] as? Map<String, Any?> ?: return spans
        val shared =
            first.filter { (key, value) -> key != "backgroundColor" && spans.all { (it["style"] as? Map<*, *>)?.get(key) == value } }
        if (shared.isEmpty()) return spans
        style.putAll(shared)
        val left = ArrayList<Map<String, Any?>>(spans.size)
        for (span in spans) {
            val own = (span["style"] as Map<*, *>).filterKeys { it !is String || !shared.containsKey(it) }
            if (own.isEmpty() && span["link"] != true) continue
            val copy = LinkedHashMap<String, Any?>(span)
            if (own.isEmpty()) copy.remove("style") else copy["style"] = own
            left.add(copy)
        }
        return left.takeIf { it.isNotEmpty() }
    }

    /** Whether [spans], which are in the order of the text, follow each other from its start to its end. */
    private fun coverAll(
        spans: List<Map<String, Any?>>,
        length: Int,
    ): Boolean {
        var at = 0
        for (span in spans) {
            val end = span["end"] as? Int
            if (span["start"] != at || end == null) return false
            at = end
        }
        return at == length
    }
}

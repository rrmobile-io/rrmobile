package io.rrmobile.reactnative.record

import java.net.URLDecoder

/**
 * Takes query parameters out of an image URL, as the option `imageUrlParamsToRemove` asks
 * (specs/platforms/react-native.md, "Options in TypeScript", rule 4). The SDK calls it from the
 * Android SDK's `transformImageUrlFn`, on the main thread, without JavaScript.
 */
internal object ImageUrls {
    /**
     * [url] without the query parameters named in [names], which match whatever their case. `*`
     * takes out the whole query and fragment. Only an http or https address is changed; the rest of
     * it, and the parameters kept, stay as they were written.
     */
    fun removeParams(
        url: String,
        names: List<String>,
    ): String {
        if (names.isEmpty() || !(url.startsWith("http://", true) || url.startsWith("https://", true))) return url
        val fragmentAt = url.indexOf('#').takeIf { it >= 0 } ?: url.length
        val queryAt = url.indexOf('?').takeIf { it in 0 until fragmentAt } ?: return url
        val base = url.substring(0, queryAt)
        if ("*" in names) return base
        val removed = names.map { it.lowercase() }.toSet()
        val kept =
            url.substring(queryAt + 1, fragmentAt).split('&').filter { pair ->
                pair.isNotEmpty() && name(pair).lowercase() !in removed
            }
        val query = if (kept.isEmpty()) "" else "?" + kept.joinToString("&")
        return base + query + url.substring(fragmentAt)
    }

    private fun name(pair: String): String {
        val raw = pair.substringBefore('=')
        return try {
            URLDecoder.decode(raw, "UTF-8")
        } catch (error: IllegalArgumentException) {
            raw
        }
    }
}

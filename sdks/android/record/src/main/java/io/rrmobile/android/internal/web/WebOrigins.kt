package io.rrmobile.android.internal.web

import java.net.URI

/**
 * The `allowedOrigins` of a recorded web view. The same strings go to `androidx.webkit` as origin
 * rules, which decide where the script runs and who can use the bridge. This class answers the
 * one question the SDK asks itself: whether the page a web view shows has a listed origin
 * (specs/platforms/android.md#web-views, rule 6). It follows `androidx.webkit`'s rules: a rule is
 * `scheme://host[:port]`, a host that starts with `*.` matches its subdomains but not itself, and
 * a rule with no port matches the scheme's default port.
 */
internal class WebOrigins private constructor(
    private val rules: List<Rule>,
) {
    private class Rule(
        val scheme: String,
        val host: String,
        val subdomains: Boolean,
        val port: Int,
    )

    fun matches(url: String?): Boolean {
        if (url == null) return false
        val uri =
            try {
                URI(url)
            } catch (_: Exception) {
                return false
            }
        val scheme = uri.scheme?.lowercase() ?: return false
        val host = uri.host?.lowercase()?.removeSurrounding("[", "]") ?: return false
        val port = if (uri.port == -1) defaultPort(scheme) else uri.port
        return rules.any { rule ->
            rule.scheme == scheme && rule.port == port &&
                if (rule.subdomains) host.endsWith(".${rule.host}") else host == rule.host
        }
    }

    /**
     * Whether [origins], as a frame's script sent them, is a list of origins that are all listed:
     * the origins of the pages around the frame. A frame with no such list is not recorded.
     */
    fun matchesAll(origins: Any?): Boolean {
        val list = origins as? List<*> ?: return false
        return list.isNotEmpty() && list.size <= MAX_AROUND && list.all { it is String && matches(it) }
    }

    companion object {
        /** More pages around a frame than any page has. */
        private const val MAX_AROUND = 16

        /** The rules, or the reason the list cannot be used (specs/api/web-views.md#options). */
        fun parse(origins: Set<String>): Result<WebOrigins> {
            if (origins.isEmpty()) return Result.failure(IllegalArgumentException("allowedOrigins must not be empty"))
            val rules = ArrayList<Rule>()
            for (origin in origins) {
                if (origin.trim() ==
                    "*"
                ) {
                    return Result.failure(IllegalArgumentException("allowedOrigins must not hold * alone; list the origins to record"))
                }
                rules
                    .add(
                        rule(origin)
                            ?: return Result
                                .failure(
                                    IllegalArgumentException(
                                        "Not an origin in allowedOrigins: $origin. An origin is a scheme, a host and an optional port, such as https://shop.example.com",
                                    ),
                                ),
                    )
            }
            return Result.success(WebOrigins(rules))
        }

        private fun rule(origin: String): Rule? {
            val separator = origin.indexOf("://")
            if (separator <= 0) return null
            val scheme = origin.substring(0, separator).lowercase()
            if (scheme != "http" && scheme != "https") return null
            var rest = origin.substring(separator + 3)
            if (rest.isEmpty() || rest.contains('/') || rest.contains('?') || rest.contains('#') || rest.contains('@')) return null
            val subdomains = rest.startsWith("*.")
            if (subdomains) rest = rest.substring(2)
            val host: String
            val port: Int
            if (rest.startsWith("[")) {
                val end = rest.indexOf(']')
                if (end < 0) return null
                host = rest.substring(1, end)
                val after = rest.substring(end + 1)
                port =
                    if (after.isEmpty()) {
                        defaultPort(scheme)
                    } else {
                        after.removePrefix(":").toIntOrNull()?.takeIf { after.startsWith(":") }
                            ?: return null
                    }
            } else {
                val colon = rest.lastIndexOf(':')
                host = if (colon < 0) rest else rest.substring(0, colon)
                port = if (colon < 0) defaultPort(scheme) else rest.substring(colon + 1).toIntOrNull() ?: return null
            }
            if (host.isEmpty() || host.contains('*') || port !in 1..65535) return null
            return Rule(scheme, host.lowercase(), subdomains, port)
        }

        private fun defaultPort(scheme: String): Int =
            when (scheme) {
                "http" -> 80
                "https" -> 443
                else -> -1
            }
    }
}

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi

/** The list of texts under [name]. */
@RRMobileInternalApi
public fun SettingsReader.texts(name: String): List<String>? = list(name, "a list of texts") { value, _ -> value as? String }

/** The patterns under [name]. Each is the text of one, or a map with `pattern` and `flags`. */
@RRMobileInternalApi
public fun SettingsReader.patterns(name: String): List<Regex>? =
    list(name, "a list of patterns") { value, at -> if (value is String) regex(value, "", at) else regex(value, at) }

/** The matchers under [name]. Each is an identifier, or a map with `pattern` and `flags`. */
@RRMobileInternalApi
public fun SettingsReader.matchers(name: String): List<Any>? =
    list(name, "a list of identifiers and patterns") { value, at -> value as? String ?: regex(value, at) }

/**
 * A list of which every entry is of the right kind. One with a wrong entry is not used at all: with
 * the rest of it alone, it could hide less than either the settings or the app asked for.
 */
private fun <T : Any> SettingsReader.list(
    name: String,
    expected: String,
    take: (value: Any, at: String) -> T?,
): List<T>? =
    read(name, expected) { value ->
        val given = value as? List<*>
        given?.mapIndexedNotNull { index, entry -> entry?.let { take(it, "$name[$index]") } }?.takeIf { it.size == given.size }
    }

private fun SettingsReader.regex(
    value: Any,
    at: String,
): Regex? {
    val map = value as? Map<*, *>
    val pattern = map?.get("pattern") as? String ?: return null
    val flags = map["flags"] ?: ""
    return (flags as? String)?.let { regex(pattern, it, at) }
}

/** A pattern that cannot be read cannot say what is safe to record: one that matches everything takes its place. */
private fun SettingsReader.regex(
    pattern: String,
    flags: String,
    at: String,
): Regex {
    val options = HashSet<RegexOption>()
    if ('i' in flags) options.add(RegexOption.IGNORE_CASE)
    if ('m' in flags) options.add(RegexOption.MULTILINE)
    return try {
        // Common Kotlin has no option for `s`, and a pattern can say it itself.
        Regex(if ('s' in flags) "(?s)$pattern" else pattern, options)
    } catch (_: Throwable) {
        tell(at, "is not a pattern that can be read here, and matches everything")
        Regex("[\\s\\S]*")
    }
}

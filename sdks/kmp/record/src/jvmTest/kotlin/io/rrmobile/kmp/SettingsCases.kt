package io.rrmobile.kmp

import io.rrmobile.kmp.internal.Json
import io.rrmobile.kmp.internal.readJson
import java.io.File
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/**
 * Runs the cases of specs/conformance/options-from-data.md for one [call], `record` or `upload`. Each
 * one is read as a map and as text. [describe] writes options with the names and values of the file.
 */
internal fun <T : Any> runSettingsCases(
    call: String,
    own: ((Throwable) -> Unit) -> T,
    fromMap: (Map<String, Any?>, T) -> T,
    fromText: (String, T) -> T,
    describe: (T) -> Map<String, Any?>,
) {
    val file =
        readJson(
            File("../../../specs/conformance/options-from-data.md").readText().substringAfter("```json").substringBefore("\n```"),
        ) as Map<*, *>
    val cases = (file["cases"] as List<*>).map(::map).filter { it["call"] == call }
    assertTrue(cases.isNotEmpty())
    for (case in cases) {
        val reports = mutableListOf<String>()
        val base = fromMap(map(case["base"]), own { reports.add(it.message.orEmpty()) })
        assertEquals(emptyList<String>(), reports, "${case["name"]}: the base")
        val settings = case["settings"]
        val results =
            listOfNotNull(
                settings?.let { { fromMap(map(it), base) } },
                { fromText(settings?.let(Json::write) ?: case["text"] as String, base) },
            )
        for (result in results) {
            reports.clear()
            val options = result()
            assertEquals(even(over(describe(base), map(case["options"]))), even(describe(options)), "${case["name"]}")
            assertEquals((case["reports"] as List<*>).toSet(), reports.map(::nameIn).toSet(), "${case["name"]}: reports")
            assertEquals(reports.size, reports.toSet().size, "${case["name"]}: each once")
            assertTrue(reports.none { "secret" in it }, "${case["name"]}: a value is quoted in $reports")
        }
    }
}

/** A report begins with "The setting <name>", or with "The settings" when none of them can be read. */
private fun nameIn(report: String): String =
    if (report.startsWith("The settings ")) "settings" else report.removePrefix("The setting ").substringBefore(' ')

/** A pattern as the file writes it. */
internal fun written(entry: Any): Any {
    if (entry !is Regex) return entry
    val flags = listOf(RegexOption.IGNORE_CASE to "i", RegexOption.MULTILINE to "m").filter { it.first in entry.options }.map { it.second }
    // The flag `s` is a part of the pattern in Kotlin Multiplatform.
    val whole = if (entry.pattern.startsWith("(?s)")) listOf("s") else emptyList()
    return mapOf("pattern" to entry.pattern.removePrefix("(?s)"), "flags" to (flags + whole).joinToString(""))
}

@Suppress("UNCHECKED_CAST")
private fun map(value: Any?): Map<String, Any?> = value as Map<String, Any?>? ?: emptyMap()

/** [change] over [base]: the maps `sampling` and `record` key by key, and every other value whole. */
private fun over(
    base: Map<*, *>,
    change: Map<*, *>,
): Map<Any?, Any?> =
    base +
        change.mapValues { (name, value) ->
            if (name == "sampling" || name == "record") over(base[name] as Map<*, *>, value as Map<*, *>) else value
        }

/** The same value with every number as a `Double`, so that 5 and 5.0 are equal. */
private fun even(value: Any?): Any? =
    when (value) {
        is Map<*, *> -> value.mapValues { even(it.value) }
        is List<*> -> value.map(::even)
        is Number -> value.toDouble()
        else -> value
    }

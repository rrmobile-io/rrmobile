package io.rrmobile.android

import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import java.io.File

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
        JSONObject(File("../../../specs/conformance/options-from-data.md").readText().substringAfter("```json").substringBefore("\n```"))
    val cases = file.getJSONArray("cases").let { list -> List(list.length()) { list.getJSONObject(it) } }.filter { it["call"] == call }
    assertTrue(cases.isNotEmpty())
    for (case in cases) {
        val reports = mutableListOf<String>()
        val base = fromMap(map(case.optJSONObject("base")), own { reports.add(it.message.orEmpty()) })
        assertEquals("${case["name"]}: the base", emptyList<String>(), reports)
        val settings = case.optJSONObject("settings")
        val results =
            listOfNotNull(
                settings?.let { { fromMap(map(it), base) } },
                { fromText(settings?.toString() ?: case.getString("text"), base) },
            )
        for (result in results) {
            reports.clear()
            val options = result()
            assertEquals("${case["name"]}", even(over(describe(base), map(case.getJSONObject("options")))), even(describe(options)))
            assertEquals("${case["name"]}: reports", (plain(case["reports"]) as List<*>).toSet(), reports.map(::nameIn).toSet())
            assertEquals("${case["name"]}: each once", reports.size, reports.toSet().size)
            assertTrue("${case["name"]}: a value is quoted in $reports", reports.none { "secret" in it })
        }
    }
}

/** A report begins with "The setting <name>", or with "The settings" when none of them can be read. */
private fun nameIn(report: String): String =
    if (report.startsWith("The settings ")) "settings" else report.removePrefix("The setting ").substringBefore(' ')

/** A pattern as the file writes it. */
internal fun written(entry: Any): Any {
    if (entry !is Regex) return entry
    val flags = listOf(RegexOption.IGNORE_CASE to "i", RegexOption.MULTILINE to "m", RegexOption.DOT_MATCHES_ALL to "s")
    return mapOf("pattern" to entry.pattern, "flags" to flags.filter { it.first in entry.options }.joinToString("") { it.second })
}

@Suppress("UNCHECKED_CAST")
private fun map(json: JSONObject?): Map<String, Any?> = plain(json ?: JSONObject()) as Map<String, Any?>

private fun plain(value: Any?): Any? =
    when (value) {
        is JSONObject -> value.keys().asSequence().associateWith { plain(value.opt(it)) }
        is JSONArray -> List(value.length()) { plain(value.opt(it)) }
        else -> value.takeUnless { it == JSONObject.NULL }
    }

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

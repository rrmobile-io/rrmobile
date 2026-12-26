package io.rrmobile.kmp

import io.rrmobile.kmp.internal.readJson
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFails
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** Options from data, on every target. The shared list of cases runs on the desktop: `OptionsFromDataTest`. */
class SettingsTest {
    @Test
    fun textIsReadAsJson() {
        assertEquals(emptyMap<String, Any?>(), readJson("{}"))
        assertEquals(
            mapOf("a" to listOf(1.0, -2.5, 1000.0, true, false, null), "b" to mapOf("c" to "x\n\u00e9\"/"), "d" to emptyList<Any>()),
            readJson(""" {"a": [1, -2.5, 1e3, true, false, null], "b":{"c":"x\n\u00E9\"\/"},"d":[ ]} """),
        )
    }

    @Test
    fun textThatIsNoJsonFailsAndDoesNotStopTheApp() {
        val open = listOf("", " ", "{", """{"a"""", """{"a":""", """{"a":1""", """"open""", """"\""", """"\u12""")
        val wrong =
            listOf(
                """{"a":1,}""",
                "{a:1}",
                "[1,]",
                "[1 2]",
                """"\u12zz"""",
                """"\x"""",
                "tru",
                "nul",
                "01",
                "1.",
                "-",
                "+1",
                "{} {}",
                "'a'",
                "NaN",
                "5f",
                "TRUE",
            )
        val deep = listOf("[".repeat(200_000), "[".repeat(200_000) + "]".repeat(200_000), """{"a":""".repeat(101) + "1" + "}".repeat(101))
        val broken = open + wrong + deep
        for (text in broken) {
            val name = text.take(20)
            assertFails(name) { readJson(text) }
            assertEquals(36, RecordOptions.from(text).inlineIconSize, name)
        }
    }

    @Test
    fun bracketsInAStringAreNotNesting() {
        val text = "[".repeat(200) + "\\\"" + "{".repeat(200)
        val written = text.replace("\\", "\\\\").replace("\"", "\\\"")
        assertEquals(mapOf("a" to text), readJson("""{"a":"$written"}"""))
    }

    @Test
    fun patternsOfSettingsMatchAsTheyWould() {
        val options =
            RecordOptions.from(
                """{"maskTextPatterns": ["\\bCH\\d{2}\\b", {"pattern": "^a.b$", "flags": "ims"}, {"pattern": "^a.b$"}], "blockSelector": ["(open", {"pattern": "(open"}]}""",
            )
        val (plain, flags, none) = options.maskTextPatterns
        assertTrue(plain.containsMatchIn("to CH93"))
        assertFalse(plain.containsMatchIn("to CH930"))
        assertTrue(flags.containsMatchIn(listOf("x", "A", "B", "y").joinToString("\n")))
        assertFalse(none.containsMatchIn("a\nb"))
        assertEquals("(open", options.blockSelector[0])
        val everything = options.blockSelector[1] as Regex
        assertTrue(everything.containsMatchIn(""))
        assertTrue(everything.containsMatchIn("any\ntext"))
    }

    @Test
    fun theFirstLevelsAreReadOnEveryTarget() {
        val reports = mutableListOf<String?>()
        val base = RecordOptions { errorHandler = { reports.add(it.message) } }
        val options =
            RecordOptions.from(
                mapOf(
                    "sampling" to mapOf("scroll" to 250, "touchMove" to false),
                    "inlineIconSize" to 40,
                    "includePii" to "yes",
                    "other" to 1,
                ),
                base,
            )
        assertEquals(250, options.sampling.scroll)
        assertEquals(null, options.sampling.touchMove)
        assertEquals(40, options.inlineIconSize)
        assertFalse(options.includePii)
        assertEquals(
            listOf<String?>(
                "The setting includePii is not true or false, and is not used.",
                "The setting other is not known, and is not used.",
            ),
            reports,
        )
    }
}

package io.rrmobile.android

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test

/** `RecordOptions.from` (specs/api/options.md, "Options from data"). */
class OptionsFromDataTest {
    @Test
    fun `every case of the shared list`() =
        runSettingsCases(
            call = "record",
            own = { report -> RecordOptions { errorHandler = report } },
            fromMap = { settings, base -> RecordOptions.from(settings, base) },
            fromText = { settings, base -> RecordOptions.from(settings, base) },
            describe = ::describe,
        )

    @Test
    fun `without a base the defaults are changed`() {
        assertTrue(RecordOptions.from("""{"includePii": true}""").includePii)
        assertEquals(36, RecordOptions.from(emptyMap()).inlineIconSize)
    }

    @Test
    fun `the code of the base stays, and the base is not changed`() {
        val mask = { _: String, _: ViewInfo -> "x" }
        val base = RecordOptions { maskTextFn = mask }
        val options = RecordOptions.from("""{"includePii": true}""", base)
        assertSame(mask, options.maskTextFn)
        assertFalse(base.includePii)
    }

    @Test
    fun `an error handler that throws does not reach the app`() {
        val base = RecordOptions { errorHandler = { error("no") } }
        assertTrue(RecordOptions.from("""{"unknown": 1, "includePii": true}""", base).includePii)
        assertSame(base, RecordOptions.from("no JSON", base))
    }

    @Test
    fun `text that is nested without end is not used`() {
        val reports = mutableListOf<Throwable>()
        val base = RecordOptions { errorHandler = { reports.add(it) } }
        assertSame(base, RecordOptions.from("""{"a":""" + "[".repeat(200_000), base))
        assertEquals(1, reports.size)
    }

    private fun describe(options: RecordOptions): Map<String, Any?> =
        mapOf(
            "checkoutEveryNth" to options.checkoutEveryNth,
            "checkoutEveryNms" to options.checkoutEveryNms,
            "maskAllInputs" to options.maskAllInputs,
            "maskInputOptions" to options.maskInputOptions.mapKeys { it.key.key },
            "maskTextKeywords" to options.maskTextKeywords,
            "maskTextPatterns" to options.maskTextPatterns.map(::written),
            "blockSelector" to options.blockSelector.map(::written),
            "ignoreSelector" to options.ignoreSelector.map(::written),
            "maskTextSelector" to options.maskTextSelector.map(::written),
            "includePii" to options.includePii,
            "inlineIconSize" to options.inlineIconSize,
            "maxInlineIconLength" to options.maxInlineIconLength,
            "maxDrawingLength" to options.maxDrawingLength,
            "sampling" to describe(options.sampling),
        )

    private fun describe(sampling: Sampling): Map<String, Any?> =
        mapOf(
            "touchMove" to (sampling.touchMove ?: false),
            "touchMoveCallback" to sampling.touchMoveCallback,
            "touchInteraction" to
                (
                    sampling.touchInteractions.mapKeys { it.key.name }.takeIf { it.isNotEmpty() && sampling.touchInteraction }
                        ?: sampling.touchInteraction
                ),
            "scroll" to sampling.scroll,
            "input" to sampling.input.name.lowercase(),
            "mutation" to sampling.mutation,
        )
}

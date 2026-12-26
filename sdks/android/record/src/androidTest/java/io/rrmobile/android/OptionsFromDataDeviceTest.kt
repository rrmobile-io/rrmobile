package io.rrmobile.android

import androidx.test.ext.junit.runners.AndroidJUnit4
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Options from data with the JSON reader and the regular expressions of a device, which are not those
 * the unit tests run with. Every case is in `OptionsFromDataTest`, among the unit tests.
 */
@RunWith(AndroidJUnit4::class)
class OptionsFromDataDeviceTest {
    @Test
    fun textIsReadOnADevice() {
        val text =
            """
            {"includePii": true, "inlineIconSize": 40.0, "checkoutEveryNth": null,
             "maskTextPatterns": ["\\bCH\\d{2}\\b", {"pattern": "^a.b$", "flags": "ims"}],
             "blockSelector": ["account_map", {"pattern": "(open"}],
             "sampling": {"touchMove": false, "touchInteraction": {"Focus": false}}}
            """.trimIndent()
        val reports = ArrayList<Throwable>()
        val options = RecordOptions.from(text, RecordOptions { errorHandler = { reports.add(it) } })
        assertTrue(options.includePii)
        assertEquals(40, options.inlineIconSize)
        assertTrue(options.maskTextPatterns[0].containsMatchIn("to CH93"))
        assertTrue(options.maskTextPatterns[1].containsMatchIn("A\nB"))
        assertEquals("account_map", options.blockSelector[0])
        assertTrue((options.blockSelector[1] as Regex).matches("any\ntext"))
        assertEquals(null, options.sampling.touchMove)
        assertEquals(1, reports.size)
    }

    @Test
    fun textThatIsNoObjectIsNotUsedOnADevice() {
        val nested = """{"includePii": true, "a": """ + "[".repeat(200_000)
        for (text in listOf("", "[]", "no JSON", """{"includePii": true""", nested)) {
            val reports = ArrayList<Throwable>()
            val options = RecordOptions.from(text, RecordOptions { errorHandler = { reports.add(it) } })
            assertFalse(options.includePii)
            assertEquals(1, reports.size)
        }
    }
}

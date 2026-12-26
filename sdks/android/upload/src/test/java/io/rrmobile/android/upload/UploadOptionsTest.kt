package io.rrmobile.android.upload

import io.rrmobile.android.RecordOptions
import io.rrmobile.android.upload.internal.Timing
import io.rrmobile.android.upload.internal.checkedOptions
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The uploader's options are written in a block, after what it cannot start without. */
class UploadOptionsTest {
    @Test
    fun `the record options are a block in the uploader's`() {
        val options =
            UploadOptions("https://replay.example.com", "key") {
                maxQueueBytes = 5_000_000
                record = RecordOptions { includePii = true }
            }
        assertEquals("https://replay.example.com", options.serverUrl)
        assertEquals("key", options.publicApiKey)
        assertEquals(5_000_000L, options.maxQueueBytes)
        assertEquals(1_800_000L, options.sessionTimeout)
        assertTrue(options.record.includePii)
    }

    @Test
    fun `every option can be set, reaches the options and stays in a copy`() {
        assertEveryOption(UploadOptions.Builder("https://replay.example.com", "key"), needed = setOf("ServerUrl", "PublicApiKey"))
    }

    @Test
    fun `a number below the least is reported and the default used`() {
        val least =
            mapOf(
                "sessionTimeout" to 0L,
                "maxQueueBytes" to 1L,
                "sendInterval" to 1_000L,
                "maxRetryInterval" to 1_000L,
                "requestTimeout" to 1_000L,
                "maxRequestBytes" to 1L,
                "maxSocketMessageBytes" to 1L,
            )

        fun options(less: Long) =
            UploadOptions("https://replay.example.com", "key") {
                sessionTimeout = least.getValue("sessionTimeout") - less
                maxQueueBytes = least.getValue("maxQueueBytes") - less
                sendInterval = least.getValue("sendInterval") - less
                maxRetryInterval = least.getValue("maxRetryInterval") - less
                requestTimeout = least.getValue("requestTimeout") - less
                maxRequestBytes = least.getValue("maxRequestBytes") - less
                maxSocketMessageBytes = least.getValue("maxSocketMessageBytes") - less
            }

        fun UploadOptions.numbers() =
            listOf(sessionTimeout, maxQueueBytes, sendInterval, maxRetryInterval, requestTimeout, maxRequestBytes, maxSocketMessageBytes)

        val errors = ArrayList<String>()
        val used = checkedOptions(options(less = 1), Timing().leastWait) { errors += it.message!!.substringBefore(' ') }
        assertEquals(least.keys.toList(), errors)
        assertEquals(UploadOptions("https://replay.example.com", "key").numbers(), used.numbers())

        errors.clear()
        assertEquals(least.values.toList(), checkedOptions(options(less = 0), Timing().leastWait) { errors += it.message!! }.numbers())
        assertEquals(emptyList<String>(), errors)
    }

    @Test
    fun `Java uses the builder`() {
        val options = UploadOptionsFromJava.options()
        assertEquals("https://replay.example.com", options.serverUrl)
        assertTrue(options.record.includePii)
    }
}

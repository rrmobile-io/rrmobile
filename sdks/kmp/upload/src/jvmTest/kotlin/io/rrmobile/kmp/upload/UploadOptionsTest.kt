package io.rrmobile.kmp.upload

import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.upload.internal.Timing
import io.rrmobile.kmp.upload.internal.checkedOptions
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/** The uploader's options are written in a block, after what it cannot start without. */
class UploadOptionsTest {
    @Test
    fun `the record options are a block in the uploader's`() {
        val options =
            UploadOptions("https://replay.example.com", "key") {
                domain = "com.example.shop"
                record = RecordOptions { includePii = true }
            }
        assertEquals("https://replay.example.com", options.serverUrl)
        assertEquals("key", options.publicApiKey)
        assertEquals("com.example.shop", options.domain)
        assertEquals(10_000_000L, options.maxQueueBytes)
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
}

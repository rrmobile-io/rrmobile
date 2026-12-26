package io.rrmobile.kmp.upload

import io.rrmobile.kmp.RecordOptions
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
}

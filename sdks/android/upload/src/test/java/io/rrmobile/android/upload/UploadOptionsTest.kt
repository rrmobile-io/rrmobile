package io.rrmobile.android.upload

import io.rrmobile.android.RecordOptions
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
    fun `Java uses the builder`() {
        val options = UploadOptionsFromJava.options()
        assertEquals("https://replay.example.com", options.serverUrl)
        assertTrue(options.record.includePii)
    }
}

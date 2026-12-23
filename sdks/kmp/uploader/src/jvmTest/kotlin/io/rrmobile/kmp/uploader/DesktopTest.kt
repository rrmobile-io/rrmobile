package io.rrmobile.kmp.uploader

import io.rrmobile.kmp.RecordOptions
import java.io.File
import java.nio.file.Files
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNotEquals
import kotlin.test.assertTrue

/** What only the desktop has of the uploader (specs/platforms/kmp.md, "Uploader"). */
class DesktopTest {
    @Test
    fun aFileKeepsTheVisitorAcrossStarts() {
        val folder = File(Files.createTempDirectory("rrmobile-visitor-test").toFile(), "made/when/missing")
        try {
            val first = VisitorStore.file(folder).visitor()
            assertTrue(Regex("[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}").matches(first))
            assertEquals(first, VisitorStore.file(folder).visitor())
            assertEquals(first, File(folder, "rrmobile-visitor").readText())
            // What is not an ID is not sent as one: a new one takes its place.
            File(folder, "rrmobile-visitor").writeText("<script>alert(1)</script>")
            val second = VisitorStore.file(folder).visitor()
            assertNotEquals(first, second)
            assertEquals(second, VisitorStore.file(folder).visitor())
        } finally {
            folder.parentFile.parentFile.parentFile.deleteRecursively()
        }
    }

    @Test
    fun aPreferencesNameThatCannotBeANodeIsRefused() {
        assertFailsWith<IllegalArgumentException> { VisitorStore.preferences("").visitor() }
        assertFailsWith<IllegalArgumentException> { VisitorStore.preferences("a/b").visitor() }
    }

    @Test
    fun startOffTheEventThreadStartsNothingAndDoesNotThrow() {
        val errors = ArrayList<String>()
        val options = UploaderOptions(
            serverUrl = "http://127.0.0.1:9/recordings/{recordingId}/events/ws",
            publicApiKey = "public_key_1",
            record = RecordOptions(errorHandler = { errors += it.message.orEmpty() }),
        )
        RRMobileUploader.start(options, VisitorStore.preferences("rrmobile-test"))
        assertEquals(listOf("RRMobileUploader.start must be called on the event dispatch thread. Nothing was started."), errors)
        // The other calls do nothing bad without a start.
        RRMobileUploader.addMeta(mapOf("plan" to "pro"))
        RRMobileUploader.stop(resetRecordingId = true)
        assertTrue(RRMobileUploader.getRecordingId().isNotEmpty())
        RRMobileUploader.stop(resetRecordingId = true)
    }
}

package io.rrmobile.kmp.uploader

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.internal.IosSdk
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertTrue

/** What is handed to the iOS SDK's uploader, and an app that has no iOS SDK: these tests run with none. */
class IosUploaderTest {
    @Test
    fun theOptionsCrossByTheirNames() {
        val map = RRMobileUploader.native(
            UploaderOptions(
                serverUrl = "https://collector.example/recordings/{recordingId}/events/ws",
                publicApiKey = "public_key",
                meta = mapOf("plan" to "pro", "seats" to 3, "trial" to false),
                sessionTimeout = 1000,
                maxQueueBytes = 2000,
                record = RecordOptions(maskAllInputs = false),
                allowedRedirects = AllowedRedirects.SAME_HOST,
                domain = "not handed over",
            ),
        )
        assertEquals("https://collector.example/recordings/{recordingId}/events/ws", map["serverUrl"])
        assertEquals("public_key", map["publicApiKey"])
        assertEquals(mapOf("plan" to "pro", "seats" to 3, "trial" to false), map["meta"])
        assertEquals(1000L, map["sessionTimeout"])
        assertEquals(2000L, map["maxQueueBytes"])
        assertEquals("sameHost", map["allowedRedirects"])
        assertEquals(false, assertIs<Map<*, *>>(map["record"])["maskAllInputs"])
        assertTrue("domain" !in map)
    }

    @Test
    fun inAnAppWithoutTheIosSdkStartReportsAndTheRestDoesNothing() {
        val errors = mutableListOf<String?>()
        RRMobileUploader.start(UploaderOptions("https://collector.example", "k", record = RecordOptions(errorHandler = { errors += it.message })))
        assertEquals(listOf<String?>(IosSdk.MISSING), errors)
        assertEquals("", RRMobileUploader.getRecordingId())
        RRMobileUploader.addCustomEvent("tag")
        RRMobileUploader.addAnnotation(Annotation.Caption("x"))
        RRMobileUploader.addMeta(mapOf("a" to 1))
        RRMobileUploader.addPageviewMeta(mapOf("a" to 1))
        RRMobileUploader.stop(resetRecordingId = true)
    }
}

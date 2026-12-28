package io.rrmobile.kmp.upload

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
        val map =
            RRMobileUpload.native(
                UploadOptions(
                    serverUrl = "https://collector.example/recordings/{recordingId}/events/ws",
                    publicApiKey = "public_key",
                ) {
                    meta = mapOf("plan" to "pro", "seats" to 3, "trial" to false)
                    sessionTimeout = 1000
                    maxQueueBytes = 2000
                    sendInterval = 3000
                    maxRetryInterval = 4000
                    requestTimeout = 5000
                    maxRequestBytes = 6000
                    maxSocketMessageBytes = 7000
                    compressRequests = true
                    record = RecordOptions { maskAllInputs = false }
                    allowedRedirects = AllowedRedirects.SAME_HOST
                    domain = "not handed over"
                },
            )
        assertEquals("https://collector.example/recordings/{recordingId}/events/ws", map["serverUrl"])
        assertEquals("public_key", map["publicApiKey"])
        assertEquals(mapOf("plan" to "pro", "seats" to 3, "trial" to false), map["meta"])
        assertEquals(1000L, map["sessionTimeout"])
        assertEquals(2000L, map["maxQueueBytes"])
        assertEquals(3000L, map["sendInterval"])
        assertEquals(4000L, map["maxRetryInterval"])
        assertEquals(5000L, map["requestTimeout"])
        assertEquals(6000L, map["maxRequestBytes"])
        assertEquals(7000L, map["maxSocketMessageBytes"])
        assertEquals(true, map["compressRequests"])
        assertEquals("sameHost", map["allowedRedirects"])
        assertEquals(false, assertIs<Map<*, *>>(map["record"])["maskAllInputs"])
        assertTrue("domain" !in map)
    }

    @Test
    fun inAnAppWithoutTheIosSdkStartReportsAndTheRestDoesNothing() {
        val errors = mutableListOf<String?>()
        RRMobileUpload
            .start(
                UploadOptions("https://collector.example", "k") {
                    record = RecordOptions { errorHandler = { errors += it.message } }
                },
            )
        assertEquals(listOf<String?>(IosSdk.MISSING), errors)
        assertEquals("", RRMobileUpload.getRecordingId())
        RRMobileUpload.addCustomEvent("tag")
        RRMobileUpload.addAnnotation(Annotation.Caption("x"))
        RRMobileUpload.addMeta(mapOf("a" to 1))
        RRMobileUpload.addPageviewMeta(mapOf("a" to 1))
        RRMobileUpload.stop(resetRecordingId = true)
    }
}

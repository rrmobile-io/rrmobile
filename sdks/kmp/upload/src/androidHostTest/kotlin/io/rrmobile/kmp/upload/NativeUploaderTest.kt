package io.rrmobile.kmp.upload

import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RecordOptions
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertSame
import io.rrmobile.android.Event as NativeEvent
import io.rrmobile.android.upload.AllowedRedirects as NativeAllowedRedirects
import io.rrmobile.android.upload.UploadOptions as NativeUploadOptions

/** What this SDK hands to the Android SDK's uploader (specs/platforms/kmp.md, "Uploader", rule 4). */
class NativeUploaderTest {
    @Test
    fun theDefaultsAreTheAndroidUploadersDefaults() {
        val ours = RRMobileUpload.native(UploadOptions(serverUrl = "https://example.com/{recordingId}", publicApiKey = "public_key"))
        val theirs = NativeUploadOptions(serverUrl = "https://example.com/{recordingId}", publicApiKey = "public_key")
        assertEquals(theirs.serverUrl, ours.serverUrl)
        assertEquals(theirs.publicApiKey, ours.publicApiKey)
        assertEquals(theirs.meta, ours.meta)
        assertEquals(theirs.sessionTimeout, ours.sessionTimeout)
        assertEquals(theirs.maxQueueBytes, ours.maxQueueBytes)
        assertEquals(theirs.allowedRedirects, ours.allowedRedirects)
        assertNull(ours.emit)
        assertEquals(theirs.record.maskAllInputs, ours.record.maskAllInputs)
    }

    @Test
    fun everyOptionIsHandedOver() {
        val seen = ArrayList<Triple<Event, Boolean, Long?>>()
        val native =
            RRMobileUpload.native(
                UploadOptions(
                    serverUrl = "https://example.com/{recordingId}",
                    publicApiKey = "public_key",
                ) {
                    meta = mapOf("plan" to "pro")
                    sessionTimeout = 1_000
                    maxQueueBytes = 2_000
                    record = RecordOptions { includePii = true }
                    emit = { event, isCheckout, sequenceId -> seen.add(Triple(event, isCheckout, sequenceId)) }
                    allowedRedirects = AllowedRedirects.SAME_HOST
                    // On Android the app's ID is the domain: this is not handed over.
                    domain = "desktop.example"
                },
            )
        assertEquals(mapOf<String, Any>("plan" to "pro"), native.meta)
        assertEquals(1_000L, native.sessionTimeout)
        assertEquals(2_000L, native.maxQueueBytes)
        assertEquals(true, native.record.includePii)
        assertEquals(NativeAllowedRedirects.SAME_HOST, native.allowedRedirects)
        val data = mapOf("tag" to "a")
        native.emit!!(NativeEvent(5, data, 9), true, 4)
        assertSame(data, seen.single().first.data)
        assertEquals(true to 4L, seen.single().second to seen.single().third)
        assertEquals(NativeAllowedRedirects.entries.map { it.name }, AllowedRedirects.entries.map { it.name })
    }
}

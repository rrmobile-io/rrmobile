package io.rrmobile.android.upload

import io.rrmobile.android.RecordOptions
import org.junit.Assert.assertEquals
import org.junit.Test

/** `UploadOptions.from` (specs/api/uploader.md, "Options from data"). The record options have a test of their own. */
class OptionsFromDataTest {
    @Test
    fun `every case of the shared list`() =
        runSettingsCases(
            call = "upload",
            own = { report -> UploadOptions("https://own.example", "own") { record = RecordOptions { errorHandler = report } } },
            fromMap = { settings, base -> UploadOptions.from(settings, base) },
            fromText = { settings, base -> UploadOptions.from(settings, base) },
            describe = ::describe,
        )

    private fun describe(options: UploadOptions): Map<String, Any?> {
        assertEquals("https://own.example", options.serverUrl)
        assertEquals("own", options.publicApiKey)
        return mapOf(
            "meta" to options.meta,
            "sessionTimeout" to options.sessionTimeout,
            "maxQueueBytes" to options.maxQueueBytes,
            "sendInterval" to options.sendInterval,
            "maxRetryInterval" to options.maxRetryInterval,
            "requestTimeout" to options.requestTimeout,
            "maxRequestBytes" to options.maxRequestBytes,
            "maxSocketMessageBytes" to options.maxSocketMessageBytes,
            "compressRequests" to options.compressRequests,
            "allowedRedirects" to
                when (options.allowedRedirects) {
                    AllowedRedirects.ANY -> "any"
                    AllowedRedirects.SAME_HOST -> "sameHost"
                    AllowedRedirects.NONE -> "none"
                },
            "record" to
                mapOf(
                    "maskAllInputs" to options.record.maskAllInputs,
                    "includePii" to options.record.includePii,
                    "blockSelector" to options.record.blockSelector,
                    "sampling" to mapOf("scroll" to options.record.sampling.scroll),
                ),
        )
    }
}

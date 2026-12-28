package io.rrmobile.android.upload.internal

import io.rrmobile.android.internal.RRMobileInternalApi
import io.rrmobile.android.internal.RecordSettings
import io.rrmobile.android.internal.SettingsReader
import io.rrmobile.android.internal.applySettings
import io.rrmobile.android.upload.AllowedRedirects
import io.rrmobile.android.upload.UploadOptions

/**
 * The uploader's options that settings hold, over the app's own (specs/api/uploader.md, "Options from
 * data"). A new option that is data gets its line here.
 */
@OptIn(RRMobileInternalApi::class)
internal object UploadSettings {
    /** What only the app sets, on any platform: where recordings go, code, and what says which app it is. */
    private val appOnly = setOf("serverUrl", "publicApiKey", "emit", "domain", "visitor")
    private val redirects =
        mapOf("any" to AllowedRedirects.ANY, "sameHost" to AllowedRedirects.SAME_HOST, "none" to AllowedRedirects.NONE)

    /** [settings] are a map or the text of a JSON object. */
    fun apply(
        settings: Any,
        base: UploadOptions,
    ): UploadOptions = applySettings(settings, base, base.record.errorHandler) { apply(it, base) }

    private fun apply(
        settings: SettingsReader,
        base: UploadOptions,
    ): UploadOptions {
        val changed =
            base.copy {
                settings.inner("meta")?.let { meta = base.meta + it.metadata() }
                settings.long("sessionTimeout")?.let { sessionTimeout = it }
                settings.long("maxQueueBytes")?.let { maxQueueBytes = it }
                settings.long("sendInterval")?.let { sendInterval = it }
                settings.long("maxRetryInterval")?.let { maxRetryInterval = it }
                settings.long("requestTimeout")?.let { requestTimeout = it }
                settings.long("maxRequestBytes")?.let { maxRequestBytes = it }
                settings.long("maxSocketMessageBytes")?.let { maxSocketMessageBytes = it }
                settings.boolean("compressRequests")?.let { compressRequests = it }
                settings.word("allowedRedirects", redirects)?.let { allowedRedirects = it }
                settings.inner("record")?.let { record = RecordSettings.apply(it, base.record) }
            }
        settings.reportOthers(appOnly)
        return changed
    }
}

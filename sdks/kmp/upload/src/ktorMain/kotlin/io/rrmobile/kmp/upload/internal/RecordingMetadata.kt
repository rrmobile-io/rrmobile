package io.rrmobile.kmp.upload.internal

import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.upload.UploadOptions

/** The recording's metadata, in the order of specs/api/uploader.md, "Recording metadata". */
internal fun metadata(
    options: UploadOptions,
    platform: Platform,
    addresses: Addresses?,
    recordingId: String,
    report: (Throwable) -> Unit,
): Map<String, Any?> {
    val payload = LinkedHashMap<String, Any?>()
    options.domain?.let { payload["domain"] = it }
    payload["includePii"] = options.record.includePii
    if (addresses?.idInAddress != true) payload["recordingId"] = recordingId
    val personal =
        if (options.record.includePii) {
            try {
                platform.personal()
            } catch (error: Throwable) {
                report(error)
                emptyMap()
            }
        } else {
            emptyMap()
        }
    for (name in listOf("visitor", "timezone")) personal[name]?.let { payload[name] = it }
    platform.language()?.let { payload["language"] = it }
    for ((name, value) in personal) if (name !in payload) payload[name] = value
    payload.putAll(options.meta)
    // The last two are the uploader's to say, whatever the meta option holds, and keep their place.
    payload.remove("recordVersion")
    payload["recordVersion"] = RecordingSession.SDK_VERSION
    // A backend converts by it: what this uploader sends is the wireframe format.
    payload.remove("eventFormat")
    payload["eventFormat"] = Uploader.EVENT_FORMAT
    return payload
}

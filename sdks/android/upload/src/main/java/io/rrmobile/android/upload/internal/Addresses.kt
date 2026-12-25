package io.rrmobile.android.upload.internal

import okhttp3.HttpUrl
import okhttp3.HttpUrl.Companion.toHttpUrlOrNull

/** Where one recording's events go. The rules are in specs/api/uploader.md, "Addresses". */
internal class Addresses private constructor(
    /** The WebSocket address. OkHttp opens a WebSocket from an http or https URL. */
    val socket: HttpUrl,
    val post: HttpUrl,
    /** False when the recording ID travels as a query parameter, because `serverUrl` had no place for it. */
    val idInAddress: Boolean,
) {
    companion object {
        /** Null when [serverUrl] is not an http, https, ws or wss URL. */
        fun of(
            serverUrl: String,
            recordingId: String,
            publicApiKey: String,
        ): Addresses? {
            var text = serverUrl.trim()
            if (text.startsWith("ws://", ignoreCase = true)) text = "http://" + text.substring(5)
            if (text.startsWith("wss://", ignoreCase = true)) text = "https://" + text.substring(6)
            text = text.replace("{recordingId}", recordingId).replace("%7BrecordingId%7D", recordingId)
            val idInAddress = text.contains(recordingId)
            var url = text.toHttpUrlOrNull() ?: return null
            if (!idInAddress) url = url.newBuilder().setQueryParameter("recordingId", recordingId).build()

            val post = url.newBuilder().encodedPath(url.encodedPath.removeSuffix("/ws").ifEmpty { "/" }).build()
            val socket = if (publicApiKey.isEmpty()) url else url.newBuilder().setQueryParameter("token", publicApiKey).build()
            return Addresses(socket, post, idInAddress)
        }
    }
}

package io.rrmobile.kmp.upload.internal

import io.ktor.http.URLBuilder
import io.ktor.http.URLProtocol
import io.ktor.http.encodedPath
import io.ktor.http.takeFrom

/** Where one recording's events go. The rules are in specs/api/uploader.md, "Addresses". */
internal class Addresses private constructor(
    val socket: String,
    val post: String,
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
            if (!text.startsWith("http://", ignoreCase = true) && !text.startsWith("https://", ignoreCase = true)) return null
            text = text.replace("{recordingId}", recordingId).replace("%7BrecordingId%7D", recordingId)
            val idInAddress = text.contains(recordingId)
            return try {
                val url = URLBuilder(text)
                if (url.host.isBlank()) return null
                if (!idInAddress) url.parameters["recordingId"] = recordingId
                val post = URLBuilder().takeFrom(url)
                post.encodedPath = post.encodedPath.removeSuffix("/ws").ifEmpty { "/" }
                post.parameters.remove("token")
                val socket = URLBuilder().takeFrom(url)
                socket.protocol = if (url.protocol.name == URLProtocol.HTTPS.name) URLProtocol.WSS else URLProtocol.WS
                if (publicApiKey.isNotEmpty()) socket.parameters["token"] = publicApiKey
                Addresses(socket.buildString(), post.buildString(), idInAddress)
            } catch (_: Throwable) {
                null
            }
        }
    }
}

package io.rrmobile.kmp.uploader

import io.rrmobile.kmp.Event
import io.rrmobile.kmp.RecordOptions

/** Which redirects the uploader follows when the backend answers with one (specs/api/uploader.md, "Redirects and cookies"). */
public enum class AllowedRedirects {
    /** Every redirect is followed. */
    ANY,

    /** A redirect is followed only to the same scheme, host and port. Any other fails the send. */
    SAME_HOST,

    /** No redirect is followed: each fails the send. */
    NONE,
}

/**
 * Options for `RRMobileUploader.start`. They are defined in specs/api/uploader.md.
 *
 * `includePii` is the recorder's option: set it in [record]. It also decides what the uploader
 * puts in the recording's metadata.
 */
public class UploaderOptions(
    /**
     * Where events are sent, for example `https://host/recordings/{recordingId}/events/ws`.
     * `{recordingId}` is replaced by the recording ID.
     */
    public val serverUrl: String,
    /** The backend's public, write-only key. Sent with every request. */
    public val publicApiKey: String,
    /** Added to the recording's metadata when the recording starts. Values are strings, numbers and booleans. */
    public val meta: Map<String, Any> = emptyMap(),
    /** Milliseconds in the background after which the app's return starts a new recording. */
    public val sessionTimeout: Long = 30 * 60 * 1000L,
    /** The most the queue of unsent events may hold, in bytes of JSON. */
    public val maxQueueBytes: Long = 10_000_000L,
    /** The recorder's options. Its `errorHandler` also receives the uploader's errors. */
    public val record: RecordOptions = RecordOptions(),
    /**
     * Also receives every event of the recorder, after the uploader has numbered it.
     * `sequenceId` is the event's place in the recording; a `recording-meta` event has none.
     */
    public val emit: ((event: Event, isCheckout: Boolean, sequenceId: Long?) -> Unit)? = null,
    /** Which redirects are followed. */
    public val allowedRedirects: AllowedRedirects = AllowedRedirects.ANY,
    /**
     * `domain` in the recording's metadata, on the desktop, where an app has no ID of its own.
     * Left out of the metadata when null. On Android and iOS the app's ID is used, and this is not.
     */
    public val domain: String? = null,
)

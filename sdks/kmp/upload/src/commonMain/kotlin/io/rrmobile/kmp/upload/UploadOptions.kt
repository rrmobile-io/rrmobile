package io.rrmobile.kmp.upload

import io.rrmobile.kmp.Event
import io.rrmobile.kmp.OptionsBuilder
import io.rrmobile.kmp.RecordOptions
import kotlin.jvm.JvmSynthetic

private const val SET_ONLY =
    "An option is set here and cannot be read. To use a property of the same name, name its object: this@Settings.meta."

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
 * Options for `RRMobileUpload.start`. They are defined in specs/api/uploader.md.
 *
 * `includePii` is the recorder's option: set it in [record]. It also decides what the uploader
 * puts in the recording's metadata.
 */
public class UploadOptions(
    /**
     * Where events are sent, for example `https://host/recordings/{recordingId}/events/ws`.
     * `{recordingId}` is replaced by the recording ID.
     */
    public val serverUrl: String,
    /** The backend's public, write-only key. Sent with every request. */
    public val publicApiKey: String,
) {
    public var meta: Map<String, Any> = emptyMap()
        internal set
    public var sessionTimeout: Long = 30 * 60 * 1000L
        internal set
    public var maxQueueBytes: Long = 10_000_000L
        internal set
    public var record: RecordOptions = RecordOptions()
        internal set
    public var emit: ((event: Event, isCheckout: Boolean, sequenceId: Long?) -> Unit)? = null
        internal set
    public var allowedRedirects: AllowedRedirects = AllowedRedirects.ANY
        internal set
    public var domain: String? = null
        internal set

    /** A copy of these options with some of them changed. */
    public fun copy(block: Builder.() -> Unit): UploadOptions = Builder(this).apply(block).build()

    private fun duplicate(): UploadOptions =
        UploadOptions(serverUrl, publicApiKey).also {
            it.meta = meta
            it.sessionTimeout = sessionTimeout
            it.maxQueueBytes = maxQueueBytes
            it.record = record
            it.emit = emit
            it.allowedRedirects = allowedRedirects
            it.domain = domain
        }

    /** Sets the options. An option can be set here and not read. */
    @OptionsBuilder
    public class Builder internal constructor(
        from: UploadOptions,
    ) {
        private val options = from.duplicate()

        /** Starts with the default of every option. */
        public constructor(serverUrl: String, publicApiKey: String) : this(UploadOptions(serverUrl, publicApiKey))

        /** Added to the recording's metadata when the recording starts. Values are strings, numbers and booleans. */
        public var meta: Map<String, Any>
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.meta
            set(value) {
                options.meta = value
            }

        /** Milliseconds in the background after which the app's return starts a new recording. */
        public var sessionTimeout: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.sessionTimeout
            set(value) {
                options.sessionTimeout = value
            }

        /** The most the queue of unsent events may hold, in bytes of JSON. */
        public var maxQueueBytes: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maxQueueBytes
            set(value) {
                options.maxQueueBytes = value
            }

        /** The recorder's options. Its `errorHandler` also receives the uploader's errors. */
        public var record: RecordOptions
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.record
            set(value) {
                options.record = value
            }

        /**
         * Also receives every event of the recorder, after the uploader has numbered it.
         * `sequenceId` is the event's place in the recording; a `recording-meta` event has none.
         */
        public var emit: ((event: Event, isCheckout: Boolean, sequenceId: Long?) -> Unit)?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.emit
            set(value) {
                options.emit = value
            }

        /** Which redirects are followed. */
        public var allowedRedirects: AllowedRedirects
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.allowedRedirects
            set(value) {
                options.allowedRedirects = value
            }

        /**
         * `domain` in the recording's metadata, on the desktop, where an app has no ID of its own.
         * Left out of the metadata when null. On Android and iOS the app's ID is used, and this is not.
         */
        public var domain: String?
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.domain
            set(value) {
                options.domain = value
            }

        public fun build(): UploadOptions = options.duplicate()
    }
}

/** [UploadOptions] with the options that [block] sets. */
@JvmSynthetic
public fun UploadOptions(
    serverUrl: String,
    publicApiKey: String,
    block: UploadOptions.Builder.() -> Unit,
): UploadOptions = UploadOptions.Builder(serverUrl, publicApiKey).apply(block).build()

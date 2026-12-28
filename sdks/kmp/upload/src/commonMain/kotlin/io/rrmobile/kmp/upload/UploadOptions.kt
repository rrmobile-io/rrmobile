package io.rrmobile.kmp.upload

import io.rrmobile.kmp.Event
import io.rrmobile.kmp.OptionsBuilder
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.upload.internal.UploadSettings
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
    public var sendInterval: Long = 5_000L
        internal set
    public var maxRetryInterval: Long = 60_000L
        internal set
    public var requestTimeout: Long = 30_000L
        internal set
    public var maxRequestBytes: Long = 65_000L
        internal set
    public var maxSocketMessageBytes: Long = 1_000_000L
        internal set
    public var compressRequests: Boolean = false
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
            it.sendInterval = sendInterval
            it.maxRetryInterval = maxRetryInterval
            it.requestTimeout = requestTimeout
            it.maxRequestBytes = maxRequestBytes
            it.maxSocketMessageBytes = maxSocketMessageBytes
            it.compressRequests = compressRequests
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

        /** Milliseconds an event waits in the queue before the queue is sent. Used only while events go by POST. */
        public var sendInterval: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.sendInterval
            set(value) {
                options.sendInterval = value
            }

        /** The longest wait after requests that failed, in milliseconds. The wait doubles after each one, up to this. */
        public var maxRetryInterval: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maxRetryInterval
            set(value) {
                options.maxRetryInterval = value
            }

        /** A request with no answer after this many milliseconds has failed. */
        public var requestTimeout: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.requestTimeout
            set(value) {
                options.requestTimeout = value
            }

        /** The most one request carries, in bytes of JSON. An event that is larger travels alone. */
        public var maxRequestBytes: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maxRequestBytes
            set(value) {
                options.maxRequestBytes = value
            }

        /** An event of more bytes than this is sent by POST, also while the WebSocket is open. */
        public var maxSocketMessageBytes: Long
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.maxSocketMessageBytes
            set(value) {
                options.maxSocketMessageBytes = value
            }

        /** Compresses the requests sent by POST with gzip. Turn it on when your backend reads them. Not used on the web. */
        public var compressRequests: Boolean
            @Deprecated(SET_ONLY, level = DeprecationLevel.ERROR)
            get() = options.compressRequests
            set(value) {
                options.compressRequests = value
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

    public companion object {
        /**
         * [base] with the options that [settings] hold, which an app can load from somewhere and so change
         * without a release: the text of a JSON object, with the names and values of specs/api/uploader.md,
         * and the record options under `record`. What the settings do not hold stays as it is in [base].
         * `serverUrl`, `publicApiKey` and options that are code are set in [base] only. It never throws: a
         * setting that cannot be used is left out and reported to the `errorHandler` of the record options.
         *
         * Do not share patterns between platforms, in `maskTextPatterns` or in a selector. Android, iOS, the
         * desktop and the web each read them with an engine of its own, so one that works on one can fail on
         * another, or match something else. Load settings with patterns for each target, and test them there.
         */
        public fun from(
            settings: String,
            base: UploadOptions,
        ): UploadOptions = UploadSettings.apply(settings, base)

        /** [base] with the options that [settings] hold, as a map. Patterns are for one platform here too. */
        public fun from(
            settings: Map<String, Any?>,
            base: UploadOptions,
        ): UploadOptions = UploadSettings.apply(settings, base)
    }
}

/** [UploadOptions] with the options that [block] sets. */
@JvmSynthetic
public fun UploadOptions(
    serverUrl: String,
    publicApiKey: String,
    block: UploadOptions.Builder.() -> Unit,
): UploadOptions = UploadOptions.Builder(serverUrl, publicApiKey).apply(block).build()

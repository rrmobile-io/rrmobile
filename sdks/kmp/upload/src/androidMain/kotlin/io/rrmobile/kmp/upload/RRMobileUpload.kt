package io.rrmobile.kmp.upload

import android.app.Application
import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.internal.Native
import io.rrmobile.android.upload.AllowedRedirects as NativeAllowedRedirects
import io.rrmobile.android.upload.RRMobileUpload as NativeUploader
import io.rrmobile.android.upload.UploadOptions as NativeUploadOptions

/**
 * The uploader on Android: the Android SDK's uploader. Every call here is a call of its own,
 * and the Android page says how it sends, what it keeps and what its metadata holds
 * (specs/platforms/kmp.md, "Uploader", rule 4).
 */
public actual object RRMobileUpload {
    /**
     * Starts the Android SDK's recorder and starts sending its events. Call it on the main
     * thread, in the `Application`. `domain` is not handed over: on Android it is the app's ID.
     * The recording says `platform: kmp` and `os: android` (feature spec 014, rules 40 and 46).
     */
    public fun start(
        application: Application,
        options: UploadOptions,
    ) {
        Native.starting(options.record) { NativeUploader.start(application, native(options)) }
    }

    public actual fun stop(resetRecordingId: Boolean) {
        NativeUploader.stop(resetRecordingId)
    }

    public actual fun getRecordingId(): String = NativeUploader.getRecordingId()

    public actual fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        NativeUploader.addCustomEvent(tag, payload)
    }

    public actual fun addAnnotation(annotation: Annotation) {
        NativeUploader.addAnnotation(Native.annotation(annotation))
    }

    public actual fun addMeta(payload: Map<String, Any>) {
        NativeUploader.addMeta(payload)
    }

    public actual fun addPageviewMeta(payload: Map<String, Any>) {
        NativeUploader.addPageviewMeta(payload)
    }

    internal fun native(options: UploadOptions): NativeUploadOptions =
        NativeUploadOptions(serverUrl = options.serverUrl, publicApiKey = options.publicApiKey) {
            meta = options.meta
            sessionTimeout = options.sessionTimeout
            maxQueueBytes = options.maxQueueBytes
            sendInterval = options.sendInterval
            maxRetryInterval = options.maxRetryInterval
            requestTimeout = options.requestTimeout
            maxRequestBytes = options.maxRequestBytes
            maxSocketMessageBytes = options.maxSocketMessageBytes
            compressRequests = options.compressRequests
            record = Native.options(options.record)
            emit = options.emit?.let { emit -> { event, isCheckout, sequenceId -> emit(Native.event(event), isCheckout, sequenceId) } }
            allowedRedirects = NativeAllowedRedirects.valueOf(options.allowedRedirects.name)
        }
}

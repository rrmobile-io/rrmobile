package io.rrmobile.kmp.uploader

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.internal.IosSdk
import io.rrmobile.kmp.uploader.face.RRMobileUploaderFaceProtocol
import kotlinx.cinterop.ExperimentalForeignApi

/**
 * The uploader on iOS: the iOS SDK's uploader. Every call here is a call of its own, and the iOS
 * page says how it sends, what it keeps and what its metadata holds (specs/platforms/kmp.md,
 * "Uploader"). In an app without the rrmobile Swift package, `start` reports that and starts
 * nothing, and every other call does nothing (feature spec 014, rules 48 and 49).
 */
@OptIn(ExperimentalForeignApi::class)
public actual object RRMobileUploader {
    private val uploaderFace: RRMobileUploaderFaceProtocol? by lazy {
        IosSdk.make("RRMobileUploaderFaceImpl") as? RRMobileUploaderFaceProtocol
    }

    /** The face for a call that starts nothing: null when the app has no iOS SDK this SDK works with. */
    private val face: RRMobileUploaderFaceProtocol? get() = uploaderFace?.takeIf { it.face == IosSdk.FACE }

    /**
     * Starts the iOS SDK's recorder and starts sending its events. Call it on the main thread.
     * `domain` is not handed over: on iOS it is the app's ID. `emit` receives each event after
     * the iOS SDK numbered it, on that SDK's own queue.
     */
    public fun start(options: UploaderOptions) {
        val report = options.record.errorHandler
        val found = uploaderFace
        val problem = IosSdk.problem(found != null, found?.face, found?.version)
        if (found == null || problem != null) {
            IosSdk.reportProblem(report, problem ?: IosSdk.MISSING)
            return
        }
        if (options.record.plugins.isNotEmpty()) IosSdk.report(report, IllegalStateException(RRMobile.PLUGINS_NOT_RUN))
        val emit = options.emit
        found.start(
            native(options),
            emit = if (emit == null) {
                // With no `emit`, no event crosses to Kotlin (feature spec 014, rule 35).
                null
            } else {
                { event, isCheckout, sequenceId ->
                    try {
                        if (event != null) emit(IosSdk.event(event), isCheckout, sequenceId?.longLongValue)
                    } catch (error: Throwable) {
                        IosSdk.report(report, error)
                    }
                }
            },
            error = IosSdk.errors(report),
        )
    }

    public actual fun stop(resetRecordingId: Boolean) {
        face?.stop(resetRecordingId)
    }

    public actual fun getRecordingId(): String = face?.recordingId().orEmpty()

    public actual fun addCustomEvent(tag: String, payload: Any?) {
        face?.addCustomEvent(tag, IosSdk.outgoing(payload))
    }

    public actual fun addAnnotation(annotation: Annotation) {
        val (type, text) = IosSdk.annotation(annotation)
        face?.addAnnotation(type, text)
    }

    public actual fun addMeta(payload: Map<String, Any>) {
        face?.addMeta(meta(payload))
    }

    public actual fun addPageviewMeta(payload: Map<String, Any>) {
        face?.addPageviewMeta(meta(payload))
    }

    /** The uploader's options that are data, by their names, with the recorder's under `record`. */
    internal fun native(options: UploaderOptions): Map<Any?, Any?> = mapOf(
        "serverUrl" to options.serverUrl,
        "publicApiKey" to options.publicApiKey,
        "meta" to meta(options.meta),
        "sessionTimeout" to options.sessionTimeout,
        "maxQueueBytes" to options.maxQueueBytes,
        "allowedRedirects" to when (options.allowedRedirects) {
            AllowedRedirects.ANY -> "any"
            AllowedRedirects.SAME_HOST -> "sameHost"
            AllowedRedirects.NONE -> "none"
        },
        "record" to IosSdk.options(options.record),
    )

    private fun meta(payload: Map<String, Any>): Map<Any?, Any?> = payload.entries.associate { (key, value) -> key to IosSdk.outgoing(value) }
}

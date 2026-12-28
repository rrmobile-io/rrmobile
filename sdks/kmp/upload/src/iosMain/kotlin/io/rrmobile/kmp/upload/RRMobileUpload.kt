package io.rrmobile.kmp.upload

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.RRMobile
import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.internal.IosAttach
import io.rrmobile.kmp.internal.IosSdk
import io.rrmobile.kmp.upload.face.RRMobileUploadFaceProtocol
import kotlinx.cinterop.ExperimentalForeignApi
import kotlin.concurrent.AtomicReference

/**
 * The uploader on iOS: the iOS SDK's uploader. Every call here is a call of its own, and the iOS
 * page says how it sends, what it keeps and what its metadata holds (specs/platforms/kmp.md,
 * "Uploader"). In an app without the rrmobile Swift package, `start` reports that and starts
 * nothing, and every other call does nothing (feature spec 014, rules 48 and 49).
 */
@OptIn(ExperimentalForeignApi::class, RRMobileInternalApi::class)
public actual object RRMobileUpload {
    private val uploaderFace: RRMobileUploadFaceProtocol? by lazy {
        IosSdk.make("RRMobileUploadFaceImpl") as? RRMobileUploadFaceProtocol
    }

    /** What ends the Compose screens' part in the recording that `start` began. */
    private val attached = AtomicReference<(() -> Unit)?>(null)

    /** The face for a call that starts nothing: null when the app has no iOS SDK this SDK works with. */
    private val face: RRMobileUploadFaceProtocol? get() = uploaderFace?.takeIf { it.face == IosSdk.FACE }

    /**
     * Starts the iOS SDK's recorder and starts sending its events. Call it on the main thread.
     * `domain` is not handed over: on iOS it is the app's ID. `emit` receives each event after
     * the iOS SDK numbered it, on that SDK's own queue. The event processors of Kotlin plugins
     * run on that queue too, before an event is sent.
     */
    public fun start(options: UploadOptions) {
        val report = options.record.errorHandler
        val found = uploaderFace
        val problem = IosSdk.problem(found != null, found?.face, found?.version)
        if (found == null || problem != null) {
            IosSdk.reportProblem(report, problem ?: IosSdk.MISSING)
            return
        }
        // The Compose screens join the recording that starts now, with these options (rule 18).
        val ended = IosAttach.started(options.record)
        attached.getAndSet(ended)?.invoke()
        val emit = options.emit
        val start = {
            found.start(
                native(options),
                // A Kotlin plugin's event processor changes what is sent (rule 34).
                process = IosSdk.processor(options.record),
                emit =
                    if (emit == null) {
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
        // A call of this SDK starts the recording, so its meta event says `kmp` (rule 40).
        val recorder = IosSdk.recorder
        if (recorder == null) start() else recorder.starting(RRMobile.PLATFORM, options.record.appVersion, options.record.appBuild, start)
    }

    public actual fun stop(resetRecordingId: Boolean) {
        face?.stop(resetRecordingId)
        attached.getAndSet(null)?.invoke()
    }

    public actual fun getRecordingId(): String = face?.recordingId().orEmpty()

    public actual fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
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
    internal fun native(options: UploadOptions): Map<Any?, Any?> =
        mapOf(
            "serverUrl" to options.serverUrl,
            "publicApiKey" to options.publicApiKey,
            "meta" to meta(options.meta),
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
            "record" to IosSdk.options(options.record),
        )

    private fun meta(payload: Map<String, Any>): Map<Any?, Any?> =
        payload.entries.associate { (key, value) -> key to IosSdk.outgoing(value) }
}

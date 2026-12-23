package io.rrmobile.kmp.uploader

import io.rrmobile.kmp.Annotation

/**
 * Not built yet on this target: the native SDK's uploader sends there, and this SDK does not
 * call it yet. The common calls do nothing, and there is no `start`.
 */
public actual object RRMobileUploader {
    public actual fun stop(resetRecordingId: Boolean) {}

    public actual fun getRecordingId(): String = ""

    public actual fun addCustomEvent(tag: String, payload: Any?) {}

    public actual fun addAnnotation(annotation: Annotation) {}

    public actual fun addMeta(payload: Map<String, Any>) {}

    public actual fun addPageviewMeta(payload: Map<String, Any>) {}
}

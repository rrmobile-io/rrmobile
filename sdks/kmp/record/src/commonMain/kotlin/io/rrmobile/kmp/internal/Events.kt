package io.rrmobile.kmp.internal

import io.rrmobile.kmp.Annotation
import io.rrmobile.kmp.RRMobileInternalApi

/** The data of the events an app adds, for the uploader, which adds some of them itself. */
@RRMobileInternalApi
public object Events {
    public const val CUSTOM: Int = 5
    public const val ANNOTATION: Int = 8

    public fun custom(
        tag: String,
        payload: Any?,
    ): Map<String, Any?> = linkedMapOf("tag" to tag, "payload" to payload)

    /** Null for a timeline marker with no text, which is ignored (specs/api/recorder.md). */
    public fun annotation(annotation: Annotation): Map<String, Any?>? {
        val data = LinkedHashMap<String, Any?>()
        when (annotation) {
            is Annotation.Caption -> {
                data["type"] = "caption"
                annotation.text?.let { data["text"] = it }
            }

            is Annotation.TimelineMarker -> {
                if (annotation.text.isEmpty()) return null
                data["type"] = "timelineMarker"
                data["text"] = annotation.text
            }
        }
        return data
    }
}

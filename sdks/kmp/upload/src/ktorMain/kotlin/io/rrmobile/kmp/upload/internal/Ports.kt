package io.rrmobile.kmp.upload.internal

import io.rrmobile.kmp.Annotation

/** The recorder's calls of a running recording, as the uploader uses them. Tests put a made-up recorder behind it. */
internal interface RecorderPort {
    fun addCustomEvent(
        tag: String,
        payload: Any?,
    )

    fun addAnnotation(annotation: Annotation)

    fun takeFullSnapshot()
}

/** What the uploader reads from the app and the machine. */
internal class Platform(
    /** The user's first language, such as `en-US`. */
    val language: () -> String?,
    /** `visitor`, `timezone`, `screenWidth`, `screenHeight` and `devicePixelRatio`. Read only with `includePii`. */
    val personal: () -> Map<String, Any>,
)

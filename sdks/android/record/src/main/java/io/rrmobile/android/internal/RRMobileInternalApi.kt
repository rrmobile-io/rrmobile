package io.rrmobile.android.internal

/**
 * Marks a declaration that only the SDK's own artifacts use: what the Compose reader in
 * `io.rrmobile.android:record-compose` needs of the recorder, and the way the recorder finds that
 * reader. It is not part of the API for apps and can change in any release, so the two artifacts
 * are always used in the same version.
 */
@RequiresOptIn(level = RequiresOptIn.Level.ERROR, message = "Internal to the rrmobile Android SDK.")
@Retention(AnnotationRetention.BINARY)
@Target(
    AnnotationTarget.CLASS,
    AnnotationTarget.FUNCTION,
    AnnotationTarget.PROPERTY,
    AnnotationTarget.TYPEALIAS,
    AnnotationTarget.CONSTRUCTOR,
)
public annotation class RRMobileInternalApi

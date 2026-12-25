package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import kotlin.concurrent.Volatile

/**
 * The `errorHandler` of the recording that Kotlin started last, for a part of the SDK that
 * reports outside a recording's own code, such as the wrapper for a web view in `record-compose`, which
 * works with or without a recording. Android keeps it here; iOS knows it by the attachment.
 */
@RRMobileInternalApi
public object Reports {
    @Volatile
    private var handler: ((Throwable) -> Unit)? = null

    /** A recording starts with this handler. */
    public fun started(errorHandler: ((Throwable) -> Unit)?) {
        handler = errorHandler
    }

    /** Tells the handler, which must not stop the app. False when there is none to tell. */
    public fun report(error: Throwable): Boolean = tell(handler, error)

    public fun tell(
        errorHandler: ((Throwable) -> Unit)?,
        error: Throwable,
    ): Boolean {
        val to = errorHandler ?: return false
        try {
            to(error)
        } catch (_: Throwable) {
        }
        return true
    }
}

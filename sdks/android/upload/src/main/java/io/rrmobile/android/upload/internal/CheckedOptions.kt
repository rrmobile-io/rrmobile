package io.rrmobile.android.upload.internal

import io.rrmobile.android.upload.UploadOptions

/**
 * An option with an invalid value is reported and replaced by its default (specs/api/uploader.md,
 * "Options"). [leastWait] is the least a wait may be, in milliseconds.
 */
internal fun checkedOptions(
    options: UploadOptions,
    leastWait: Long,
    report: (Throwable) -> Unit,
): UploadOptions {
    val defaults = UploadOptions(options.serverUrl, options.publicApiKey)

    fun checked(
        name: String,
        value: Long,
        least: Long,
        default: Long,
    ): Long {
        if (value >= least) return value
        report(IllegalArgumentException("$name must be $least or more, but is $value; using the default"))
        return default
    }
    return options.copy {
        sessionTimeout = checked("sessionTimeout", options.sessionTimeout, 0, defaults.sessionTimeout)
        maxQueueBytes = checked("maxQueueBytes", options.maxQueueBytes, 1, defaults.maxQueueBytes)
        sendInterval = checked("sendInterval", options.sendInterval, leastWait, defaults.sendInterval)
        maxRetryInterval = checked("maxRetryInterval", options.maxRetryInterval, leastWait, defaults.maxRetryInterval)
        requestTimeout = checked("requestTimeout", options.requestTimeout, leastWait, defaults.requestTimeout)
        maxRequestBytes = checked("maxRequestBytes", options.maxRequestBytes, 1, defaults.maxRequestBytes)
        maxSocketMessageBytes =
            checked("maxSocketMessageBytes", options.maxSocketMessageBytes, 1, defaults.maxSocketMessageBytes)
    }
}

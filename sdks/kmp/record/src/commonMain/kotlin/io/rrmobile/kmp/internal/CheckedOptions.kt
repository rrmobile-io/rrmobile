package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions

/**
 * [options] with the default of `maxDrawingLength` where it is below 0, which is reported. The
 * native SDKs check the options they are given themselves; this is for what Kotlin reads alone.
 */
@RRMobileInternalApi
public fun checkedOptions(options: RecordOptions): RecordOptions {
    if (options.maxDrawingLength >= 0) return options
    Reports.tell(options.errorHandler, IllegalArgumentException("Invalid value for maxDrawingLength; using the default"))
    return options.copy { maxDrawingLength = RecordOptions().maxDrawingLength }
}

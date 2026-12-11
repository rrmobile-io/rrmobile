package com.example.rrmobile

/**
 * Options for [RRMobile.record]. Every property has a default.
 *
 * The options are defined in specs/api/options.md. This class gains a property
 * for each of them as the recorder learns to honour it; an option that would
 * do nothing is not offered.
 */
class RecordOptions(
    /** Put the device model and the user's language in every meta event. */
    val includePii: Boolean = false,
    /** Receives every error the recorder catches. The recorder never throws into the app. */
    val errorHandler: ((error: Throwable) -> Unit)? = null,
)

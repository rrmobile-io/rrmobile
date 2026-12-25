package io.rrmobile.kmp.upload

import io.rrmobile.kmp.Annotation

/**
 * The uploader (specs/api/uploader.md, and specs/platforms/kmp.md, "Uploader"). It starts the
 * recorder, gives the recording an ID and sends the events to a backend with the rrweb Cloud
 * protocol.
 *
 * Common code holds the calls of a started uploader. `start` is declared by each target, with
 * that target's own arguments, so shared code cannot start a recording. No call here throws. An
 * app that uses the uploader does not call `RRMobile.record` itself.
 */
public expect object RRMobileUpload {
    /**
     * Stops the recorder and closes the recording. With [resetRecordingId] the next `start`
     * begins a new recording; without it the next `start` carries on with the same one.
     */
    public fun stop(resetRecordingId: Boolean)

    /** The recording ID. When there is none yet, this makes the one the next `start` uses. */
    public fun getRecordingId(): String

    /**
     * Adds a custom event. Before the recording has started, the event is kept with the time
     * of this call and sent once it has.
     */
    public fun addCustomEvent(
        tag: String,
        payload: Any? = null,
    )

    /** Adds a caption or a timeline marker. Kept like a custom event before the recording has started. */
    public fun addAnnotation(annotation: Annotation)

    /** Adds to the recording's metadata. Values are strings, numbers and booleans. */
    public fun addMeta(payload: Map<String, Any>)

    /** Adds metadata for the current screen. Values are strings, numbers and booleans. */
    public fun addPageviewMeta(payload: Map<String, Any>)
}

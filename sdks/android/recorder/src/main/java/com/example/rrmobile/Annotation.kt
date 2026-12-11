package com.example.rrmobile

/** What [RRMobile.addAnnotation] adds to a recording. */
sealed class Annotation {
    /** Shows [text] as a caption during replay until the next caption. No text clears the caption. */
    class Caption(val text: String? = null) : Annotation()

    /** Puts a marker with [text] on the replay timeline. A marker with empty text is ignored. */
    class TimelineMarker(val text: String) : Annotation()
}

/** One item of [RRMobile.recordAsFlow]: an event, and whether it belongs to a checkout. */
data class RecordedEvent(val event: Event, val isCheckout: Boolean)

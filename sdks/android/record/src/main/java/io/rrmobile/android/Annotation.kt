package io.rrmobile.android

/** What [RRMobile.addAnnotation] adds to a recording. */
public sealed class Annotation {
    /** Shows [text] as a caption during replay until the next caption. No text clears the caption. */
    public class Caption(
        public val text: String? = null,
    ) : Annotation()

    /** Puts a marker with [text] on the replay timeline. A marker with empty text is ignored. */
    public class TimelineMarker(
        public val text: String,
    ) : Annotation()
}

/** One item of [RRMobile.recordAsFlow]: an event, and whether it belongs to a checkout. */
public data class RecordedEvent(
    val event: Event,
    val isCheckout: Boolean,
)

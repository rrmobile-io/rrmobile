@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp

import io.rrmobile.kmp.internal.jsGet
import io.rrmobile.kmp.internal.jsIsObject
import io.rrmobile.kmp.internal.jsNumber
import io.rrmobile.kmp.internal.jsParse
import io.rrmobile.kmp.internal.jsStringify
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

/**
 * One event of a recording on the web: rrweb's own JavaScript object, and not a copy of it
 * (specs/platforms/kmp.md, "Web"). Every event of the page comes this way, rrweb's and those of
 * the Compose canvas, which are rrweb events too.
 *
 * An app makes one only to answer [WebOptions.eventProcessor] with another event than the one it
 * was given (feature spec 015, rule 69): from a JavaScript object, or from JSON with [fromJson].
 * What the object holds is not checked.
 */
public class RRWebEvent(
    /** rrweb's object, as rrweb gave it to `emit`. */
    public val raw: JsAny,
) {
    /** rrweb's event type. */
    public val type: Int get() = jsNumber(raw, "type").toInt()

    /** Milliseconds since 1970, by rrweb's clock. */
    public val timestamp: Long get() = jsNumber(raw, "timestamp").toLong()

    /** The event's data, as rrweb made it. */
    public val data: JsAny? get() = jsGet(raw, "data")

    /** The event as rrweb's JSON, one object. */
    public fun toJson(): String = jsStringify(raw)

    override fun toString(): String = toJson()

    public companion object {
        /**
         * An event from rrweb's JSON, one object. Throws when [json] is no JSON, or no object:
         * inside [WebOptions.eventProcessor] that is reported, and the event it was given is
         * recorded unchanged.
         */
        public fun fromJson(json: String): RRWebEvent {
            val raw = jsParse(json)
            require(raw != null && jsIsObject(raw)) { "An rrweb event is a JSON object." }
            return RRWebEvent(raw)
        }
    }
}

/** What `recordAsFlow` delivers on the web: an event, and whether it belongs to a checkout. */
public class RecordedRRWebEvent(
    public val event: RRWebEvent,
    public val isCheckout: Boolean,
)

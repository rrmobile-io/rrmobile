@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp

import io.rrmobile.kmp.internal.jsGet
import io.rrmobile.kmp.internal.jsNumber
import io.rrmobile.kmp.internal.jsStringify
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

/**
 * One event of a recording on the web: rrweb's own JavaScript object, and not a copy of it
 * (specs/platforms/kmp.md, "Web"). Every event of the page comes this way, rrweb's and those of
 * the Compose canvas, which are rrweb events too.
 */
public class RRWebEvent @RRMobileInternalApi constructor(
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
}

/** What `recordAsFlow` delivers on the web: an event, and whether it belongs to a checkout. */
public class RecordedRRWebEvent(public val event: RRWebEvent, public val isCheckout: Boolean)

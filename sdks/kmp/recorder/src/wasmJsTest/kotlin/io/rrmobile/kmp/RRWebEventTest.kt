@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp

import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertSame

private fun parse(text: String): JsAny = js("JSON.parse(text)")

private fun tagOf(data: JsAny?): String = js("data.tag")

/** An event on the web is rrweb's own object under a Kotlin type (feature spec 015, rule 23). */
class RRWebEventTest {
    @Test
    fun readsTheTypeAndTheTimeAndWritesRrwebsJson() {
        val json = """{"type":5,"data":{"tag":"checkout","payload":{"step":1}},"timestamp":1766500000123}"""
        val raw = parse(json)
        val event = RRWebEvent(raw)
        assertEquals(5, event.type)
        assertEquals(1766500000123L, event.timestamp)
        assertEquals("checkout", tagOf(event.data))
        assertEquals(json, event.toJson())
        assertEquals(json, event.toString())
        // Not a copy: the object rrweb made.
        assertSame(raw, event.raw)
    }
}

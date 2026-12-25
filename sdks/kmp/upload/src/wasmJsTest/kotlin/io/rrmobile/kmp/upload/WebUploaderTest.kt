@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp.upload

import io.rrmobile.kmp.RRWebEvent
import io.rrmobile.kmp.RecordOptions
import io.rrmobile.kmp.WebOptions
import io.rrmobile.kmp.internal.WebRecording
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertSame
import kotlin.test.assertTrue

private fun parse(text: String): JsAny = js("JSON.parse(text)")

private fun text(
    options: JsAny,
    key: String,
): String = js("String(options[key])")

private fun json(
    options: JsAny,
    key: String,
): String = js("JSON.stringify(options[key])")

private fun has(
    options: JsAny,
    key: String,
): Boolean = js("key in options")

private fun pluginName(options: JsAny): String = js("options.plugins[0].name")

/** rrweb's browser client calls its `emit` option with each event, and with nothing else. */
private fun callEmit(
    options: JsAny,
    event: JsAny?,
): Unit = js("{ options.emit(event); }")

/**
 * What the uploader hands rrweb's browser client on the web (feature spec 015, rules 43 to 47).
 * The client itself is not run here: it needs a page.
 */
class WebUploaderTest {
    private val errors = ArrayList<String>()
    private val report: (Throwable) -> Unit = { errors.add(it.message.orEmpty()) }

    private fun options(
        emit: ((io.rrmobile.kmp.Event, Boolean, Long?) -> Unit)? = null,
        meta: Map<String, Any> = emptyMap(),
    ) = UploadOptions(
        serverUrl = "https://replay.example.com/recordings/{recordingId}/events/ws",
        publicApiKey = "public_key_made_up",
        meta = meta,
        record = RecordOptions(includePii = true),
        emit = emit,
    )

    @Test
    fun theClientGetsItsOwnOptionsAndRrwebsWithThePlugin() {
        val client =
            clientOptions(
                options(meta = mapOf("plan" to "pro", "eventFormat" to "wireframe")),
                WebOptions(blockClass = "private"),
                null,
                report,
            )
        assertEquals("https://replay.example.com/recordings/{recordingId}/events/ws", text(client, "serverUrl"))
        assertEquals("public_key_made_up", text(client, "publicApiKey"))
        assertEquals("true", text(client, "includePii"))
        assertEquals("rrmobile-kmp", text(client, "jsEntrypoint"))
        // The app's meta cannot say that the events are anything but rrweb's.
        assertEquals("""{"plan":"pro","eventFormat":"rrweb"}""", json(client, "meta"))
        assertEquals("private", text(client, "blockClass"))
        assertEquals("rrmobile/compose@1", pluginName(client))
        // With no emit given, the client is given none.
        assertFalse(has(client, "emit"))
        assertEquals(emptyList(), errors)
    }

    @Test
    fun emitReceivesRrwebsOwnObjectAndTheNumberTheClientGaveIt() {
        val received = ArrayList<Pair<RRWebEvent, Long?>>()
        val client = clientOptions(options(), WebOptions(), { event, sequenceId -> received.add(event to sequenceId) }, report)
        val numbered = parse("""{"type":3,"data":{"source":0},"timestamp":1766500000123,"sequenceId":7}""")
        callEmit(client, numbered)
        callEmit(client, parse("""{"type":5,"data":{"tag":"page-hidden","payload":{}},"timestamp":1766500000456}"""))
        // Nothing that is no event reaches Kotlin.
        callEmit(client, null)

        assertEquals(2, received.size)
        assertSame(numbered, received[0].first.raw)
        assertEquals(3, received[0].first.type)
        assertEquals(1766500000123L, received[0].first.timestamp)
        assertEquals(7L, received[0].second)
        assertTrue(received[0].first.toJson().contains(""""sequenceId":7"""))
        assertNull(received[1].second)
        assertEquals(emptyList(), errors)
    }

    @Test
    fun anEmitThatThrowsIsReportedAndDoesNotStopTheClient() {
        val client = clientOptions(options(), WebOptions(), { _, _ -> error("no room") }, report)
        callEmit(client, parse("""{"type":4,"data":{},"timestamp":1,"sequenceId":0}"""))
        assertEquals(listOf("no room"), errors)
    }

    @Test
    fun theCommonEmitIsReportedAndNeverCalled() {
        var called = 0
        val client = clientOptions(options(emit = { _, _, _ -> called += 1 }), WebOptions(), null, report)
        assertFalse(has(client, "emit"))
        assertEquals(0, called)
        assertEquals(1, errors.size)
        assertTrue(errors[0].contains("UploadOptions.emit"))
    }

    @Test
    fun noServerUrlStartsNothing() {
        assertFailsWith<IllegalArgumentException> {
            clientOptions(UploadOptions(serverUrl = " ", publicApiKey = "public_key_made_up"), WebOptions(), null, report)
        }
        val reported = ArrayList<String>()
        RRMobileUpload.start(
            UploadOptions(
                serverUrl = "",
                publicApiKey = "public_key_made_up",
                record = RecordOptions(errorHandler = { reported.add(it.message.orEmpty()) }),
            ),
        )
        assertEquals(1, reported.size)
        assertTrue(reported[0].contains("serverUrl"))
        // Nothing was attached: no canvas joins a recording that did not start.
        assertFalse(WebRecording.isAttached)
    }
}

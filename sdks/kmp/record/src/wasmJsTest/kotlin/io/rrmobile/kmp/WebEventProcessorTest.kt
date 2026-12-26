@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp

import io.rrmobile.kmp.internal.WebRecording
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertSame
import kotlin.test.assertTrue

private fun parseJs(text: String): JsAny = js("JSON.parse(text)")

private fun stringify(value: JsAny): String = js("JSON.stringify(value)")

private fun pluginNames(options: JsAny): String = js("options.plugins.map((plugin) => plugin.name).join(',')")

private fun hasObserver(
    options: JsAny,
    index: Int,
): Boolean = js("typeof options.plugins[index].observer === 'function'")

/** rrweb's own loop over its plugins' processors, as its `record` runs it before `emit`. */
private fun throughPlugins(
    options: JsAny,
    event: JsAny,
): JsAny =
    js("{ let e = event; for (const plugin of options.plugins || []) if (plugin.eventProcessor) e = plugin.eventProcessor(e); return e; }")

private fun setScrubbed(raw: JsAny): Unit = js("{ raw.data.scrubbed = true; }")

/** A plugin event of the canvas's as the page's rrweb hands it on: the SDK's plugin unwraps it. */
private const val GUEST_EVENT =
    """{"type":6,"data":{"plugin":"rrmobile/compose@1","payload":{"type":5,"data":{"tag":"from-canvas","payload":{}}}},"timestamp":7}"""

/** `WebOptions.eventProcessor` (feature spec 015, rules 66 to 72). */
class WebEventProcessorTest {
    @Test
    fun withoutOneRrwebGetsOnlyTheSdksPlugin() {
        assertEquals("rrmobile/compose@1", pluginNames(WebRecording.rrwebOptions(RecordOptions(), WebOptions())))
    }

    @Test
    fun itIsAPluginOfRrwebsGivenLastWithNoObserver() {
        val options = WebRecording.rrwebOptions(RecordOptions(), WebOptions { eventProcessor = { it } })
        assertEquals("rrmobile/compose@1,rrmobile/kotlin-event-processor@1", pluginNames(options))
        assertTrue(!hasObserver(options, 1))
    }

    @Test
    fun itChangesAnEventInPlaceAndRrwebGetsTheSameObject() {
        val seen = ArrayList<Int>()
        val options =
            WebRecording.rrwebOptions(
                RecordOptions(),
                WebOptions {
                    eventProcessor = { event ->
                        seen += event.type
                        setScrubbed(event.raw)
                        event
                    }
                },
            )
        val event = parseJs("""{"type":3,"data":{"source":5,"text":"secret"},"timestamp":1}""")
        val out = throughPlugins(options, event)
        assertSame(event, out)
        assertEquals(listOf(3), seen)
        assertEquals("""{"type":3,"data":{"source":5,"text":"secret","scrubbed":true},"timestamp":1}""", stringify(out))
    }

    @Test
    fun itMayAnswerAnotherEvent() {
        val options =
            WebRecording.rrwebOptions(
                RecordOptions(),
                WebOptions {
                    eventProcessor = {
                        RRWebEvent.fromJson("""{"type":5,"data":{"tag":"replaced","payload":{}},"timestamp":${it.timestamp}}""")
                    }
                },
            )
        val out = throughPlugins(options, parseJs("""{"type":3,"data":{"source":5,"text":"secret"},"timestamp":42}"""))
        assertEquals("""{"type":5,"data":{"tag":"replaced","payload":{}},"timestamp":42}""", stringify(out))
    }

    @Test
    fun itSeesACanvasEventAsItWillBeRecorded() {
        // Rule 67: the SDK's plugin has turned the canvas's plugin event into the event it carries.
        val seen = ArrayList<String>()
        val options =
            WebRecording.rrwebOptions(
                RecordOptions(),
                WebOptions {
                    eventProcessor = {
                        seen += it.toJson()
                        it
                    }
                },
            )
        throughPlugins(options, parseJs(GUEST_EVENT))
        assertEquals(listOf("""{"type":5,"data":{"tag":"from-canvas","payload":{}},"timestamp":7}"""), seen)
    }

    @Test
    fun oneThatThrowsIsReportedAndTheEventIsRecordedUnchanged() {
        val errors = ArrayList<Throwable>()
        val options =
            WebRecording.rrwebOptions(
                RecordOptions { errorHandler = { errors += it } },
                WebOptions { eventProcessor = { throw IllegalStateException("scrubber failed") } },
            )
        val event = parseJs("""{"type":3,"data":{"source":5,"text":"kept"},"timestamp":1}""")
        val out = throughPlugins(options, event)
        assertSame(event, out)
        assertEquals("""{"type":3,"data":{"source":5,"text":"kept"},"timestamp":1}""", stringify(out))
        assertEquals(listOf("scrubber failed"), errors.map { it.message })
    }

    @Test
    fun anErrorHandlerThatThrowsDoesNotReachRrweb() {
        val options =
            WebRecording.rrwebOptions(
                RecordOptions { errorHandler = { throw IllegalStateException("handler") } },
                WebOptions { eventProcessor = { throw IllegalStateException("processor") } },
            )
        val event = parseJs("""{"type":4,"data":{},"timestamp":1}""")
        assertSame(event, throughPlugins(options, event))
    }

    @Test
    fun anEventIsMadeFromJsonAndOnlyFromAnObject() {
        assertEquals(5, RRWebEvent.fromJson("""{"type":5,"data":{},"timestamp":9}""").type)
        assertFailsWith<IllegalArgumentException> { RRWebEvent.fromJson("[1,2]") }
        assertFailsWith<IllegalArgumentException> { RRWebEvent.fromJson("null") }
        assertFailsWith<Throwable> { RRWebEvent.fromJson("not json") }
    }
}

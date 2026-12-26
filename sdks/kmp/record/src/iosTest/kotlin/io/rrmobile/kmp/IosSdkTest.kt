package io.rrmobile.kmp

import io.rrmobile.kmp.internal.IosSdk
import kotlinx.cinterop.BetaInteropApi
import kotlinx.cinterop.ExperimentalForeignApi
import platform.Foundation.NSJSONSerialization
import platform.Foundation.NSString
import platform.Foundation.NSUTF8StringEncoding
import platform.Foundation.create
import platform.Foundation.dataUsingEncoding
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertTrue

/**
 * What crosses to the iOS SDK and back (feature spec 014, rules 29, 32 and 35), and an app that
 * has no iOS SDK (rules 48 and 49): these tests run with none.
 */
@OptIn(RRMobileInternalApi::class, BetaInteropApi::class, ExperimentalForeignApi::class)
class IosSdkTest {
    @Test
    fun theOptionsThatAreDataCrossByTheirNames() {
        val map =
            IosSdk.options(
                RecordOptions {
                    checkoutEveryNth = 200
                    maskAllInputs = false
                    maskInputOptions = mapOf(InputKind.Email to true)
                    maskTextKeywords = listOf("iban")
                    maskTextPatterns = listOf(Regex("[a-z]+", RegexOption.IGNORE_CASE))
                    blockSelector = listOf("ad", Regex("^promo-", setOf(RegexOption.MULTILINE, RegexOption.IGNORE_CASE)), 7)
                    includePii = true
                    inlineIconSize = 0
                    maxInlineIconLength = 5_000
                    maxDrawingLength = 6_000
                    this.sampling =
                        Sampling {
                            touchMove = null
                            input = InputSampling.Last
                            touchInteractions = mapOf(TouchInteraction.Focus to false)
                        }
                    maskTextFn = { text, _ -> text }
                    plugins = listOf(RecordPlugin("mine"))
                    appVersion = "9"
                },
            )
        assertEquals(200, map["checkoutEveryNth"])
        assertTrue("checkoutEveryNms" !in map, "an option that is not set is not handed over")
        assertEquals(false, map["maskAllInputs"])
        assertEquals(mapOf("email" to true), map["maskInputOptions"])
        assertEquals(listOf("iban"), map["maskTextKeywords"])
        assertEquals(listOf(mapOf("pattern" to "[a-z]+", "flags" to "i")), map["maskTextPatterns"])
        assertEquals(listOf("ad", mapOf("pattern" to "^promo-", "flags" to "im")), map["blockSelector"])
        assertEquals(true, map["includePii"])
        assertEquals(0, map["inlineIconSize"])
        assertEquals(5_000, map["maxInlineIconLength"])
        assertEquals(6_000, map["maxDrawingLength"])
        val sampling = assertIs<Map<*, *>>(map["sampling"])
        assertTrue("touchMove" in sampling)
        assertNull(sampling["touchMove"])
        assertEquals("last", sampling["input"])
        assertEquals(mapOf("Focus" to false), sampling["touchInteractions"])
        // What is Kotlin code, and what the iOS SDK cannot be told yet, stays here.
        assertEquals(
            setOf(
                "checkoutEveryNth",
                "maskAllInputs",
                "maskInputOptions",
                "maskTextKeywords",
                "maskTextPatterns",
                "blockSelector",
                "ignoreSelector",
                "maskTextSelector",
                "includePii",
                "inlineIconSize",
                "maxInlineIconLength",
                "maxDrawingLength",
                "sampling",
            ),
            map.keys,
        )
    }

    @Test
    fun aPayloadCrossesAsWhatJsonHas() {
        val out = IosSdk.outgoing(mapOf("n" to 1.toByte(), "f" to 1.5f, "list" to arrayOf(1, "a", null), 3 to Regex("x"), "on" to true))
        assertEquals(mapOf("n" to 1, "f" to 1.5, "list" to listOf(1, "a", null), "3" to "x", "on" to true), out)
    }

    @Test
    fun anEventOfTheIosSdkBecomesKotlinsOwn() {
        val json =
            """{"type":3,"timestamp":1700000000123,""" +
                """"data":{"on":true,"off":false,"n":1,"half":0.5,"none":null,"list":["a",{"deep":null}]}}"""

        @Suppress("CAST_NEVER_SUCCEEDS")
        val bytes = (json as NSString).dataUsingEncoding(NSUTF8StringEncoding)!!

        @Suppress("UNCHECKED_CAST")
        val parsed = NSJSONSerialization.JSONObjectWithData(bytes, 0u, null) as Map<Any?, *>
        val event = IosSdk.event(parsed)
        assertEquals(3, event.type)
        assertEquals(1700000000123, event.timestamp)
        assertEquals(true, event.data["on"])
        assertEquals(false, event.data["off"])
        assertTrue("none" in event.data)
        assertNull(event.data["none"])
        assertEquals(listOf("a", mapOf("deep" to null)), event.data["list"])
        assertEquals(
            """{"type":3,"data":{"on":true,"off":false,"n":1,"half":0.5,"none":null,"list":["a",{"deep":null}]},"timestamp":1700000000123}"""
                .length,
            event.toJson().length,
        )
        assertTrue(
            """"on":true""" in event.toJson() && """"n":1,""" in event.toJson() && """"half":0.5""" in event.toJson(),
            event.toJson(),
        )
    }

    @Test
    fun theEventProcessorsOfKotlinsPluginsAreOneFunctionForTheFace() {
        assertNull(
            IosSdk.processor(
                RecordOptions {
                    plugins = listOf(RecordPlugin("observes", observer = { _, _, _ -> {} }))
                },
            ),
        )
        val errors = mutableListOf<String?>()
        val process =
            IosSdk.processor(
                RecordOptions {
                    this.plugins =
                        listOf(
                            // The plugins' processors run in the order the plugins were given.
                            RecordPlugin(
                                "first",
                                eventProcessor = { event ->
                                    if (event.type == 5) Event(event.type, event.data + ("first" to 1), event.timestamp) else event
                                },
                            ),
                            RecordPlugin("fails", eventProcessor = { event -> if (event.type == 6) error("failed") else event }),
                            RecordPlugin(
                                "second",
                                eventProcessor = { event ->
                                    if (event.type ==
                                        5
                                    ) {
                                        Event(event.type, event.data + ("second" to event.data["first"]), event.timestamp)
                                    } else {
                                        event
                                    }
                                },
                            ),
                        )
                    errorHandler = { errors += it.message }
                },
            )!!
        // An event that a processor changed crosses back as a map.
        val changed = process(mapOf("type" to 5, "data" to mapOf("tag" to "t"), "timestamp" to 1_700_000_000_123L))!!
        assertEquals(5, changed["type"])
        assertEquals(1_700_000_000_123L, changed["timestamp"])
        assertEquals(mapOf<String, Any?>("tag" to "t", "first" to 1, "second" to 1), changed["data"])
        // One that none changed does not cross back.
        assertNull(process(mapOf("type" to 3, "data" to mapOf("source" to 2), "timestamp" to 1L)))
        // A processor that fails is reported and skipped for that event.
        assertNull(process(mapOf("type" to 6, "data" to mapOf("plugin" to "p"), "timestamp" to 2L)))
        assertEquals(listOf<String?>("failed"), errors)
        assertNull(process(null))
    }

    @Test
    fun aFaceWithAnotherNumberIsNotUsed() {
        assertNull(IosSdk.problem(found = true, face = IosSdk.FACE, version = "0.2.0"))
        assertEquals(IosSdk.MISSING, IosSdk.problem(found = false, face = null, version = null))
        val other = IosSdk.problem(found = true, face = 2, version = "9.0.0")
        assertTrue(other != null && "9.0.0" in other && "number 2" in other)
    }

    @Test
    fun inAnAppWithoutTheIosSdkRecordReportsAndStartsNothing() {
        val errors = mutableListOf<String?>()
        val stop = RRMobile.record(RecordOptions { errorHandler = { errors += it.message } }) { _, _ -> error("no event is made") }
        stop()
        assertEquals(listOf<String?>(IosSdk.MISSING), errors)
        RRMobile.attach(AttachOptions { errorHandler = { errors += it.message } })()
        assertEquals(listOf<String?>(IosSdk.MISSING, IosSdk.MISSING), errors)
    }

    @Test
    fun inAnAppWithoutTheIosSdkEveryOtherCallDoesNothing() {
        RRMobile.setScreenName("Checkout")
        RRMobile.addCustomEvent("tag", mapOf("a" to 1))
        RRMobile.addAnnotation(Annotation.TimelineMarker("Paid"))
        RRMobile.takeFullSnapshot()
        assertNull(IosSdk.recorder)
        assertNull(IosSdk.make("RRMobileRecordFaceImpl"))
    }
}

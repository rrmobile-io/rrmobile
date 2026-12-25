@file:OptIn(ExperimentalWasmJsInterop::class, RRMobileInternalApi::class)

package io.rrmobile.kmp

import io.rrmobile.kmp.internal.WebRecording
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/** The options as JSON. A function and a set have no JSON: a function is left out, and a set is `{}`. */
private fun json(options: JsAny): String = js("JSON.stringify(options)")

private fun has(
    options: JsAny,
    key: String,
): Boolean = js("key in options")

private fun kindOf(
    options: JsAny,
    key: String,
): String = js("typeof options[key]")

private fun pluginCount(options: JsAny): Int = js("options.plugins.length")

private fun pluginName(options: JsAny): String = js("options.plugins[0].name")

private fun pluginBlockClass(options: JsAny): String = js("String(options.plugins[0].options.blockClass)")

private fun ignoredCss(options: JsAny): String = js("Array.from(options.ignoreCSSAttributes).join(',')")

/** What Kotlin hands rrweb when it starts it (feature spec 015, rules 28 to 34). */
class WebOptionsTest {
    @Test
    fun theDefaultsHandOverWhatMeansTheSameInRrwebAndLeaveTheRestToRrweb() {
        val options = WebRecording.rrwebOptions(RecordOptions(), WebOptions())
        assertEquals(
            """{"maskAllInputs":true,"sampling":{"mousemove":50,"mousemoveCallback":500,"scroll":100,"input":"all"},"plugins":[{"name":"rrmobile/compose@1","options":{}}]}""",
            json(options),
        )
        // The SDK gives rrweb no `emit` here: `record` adds its own, and rrweb's browser client has one.
        assertFalse(has(options, "emit"))
        assertFalse(has(options, "errorHandler"))
        // Nothing that records a pixel is ever handed over (rule 8).
        for (key in listOf("recordCanvas", "inlineImages", "dataURLOptions")) assertFalse(has(options, key), key)
        assertEquals(1, pluginCount(options))
        assertEquals("rrmobile/compose@1", pluginName(options))
    }

    @Test
    fun theRecordersOptionsBecomeRrwebsOwn() {
        val options =
            WebRecording.rrwebOptions(
                RecordOptions(
                    errorHandler = {},
                    checkoutEveryNth = 200,
                    checkoutEveryNms = 60_000,
                    maskAllInputs = false,
                    maskInputOptions = mapOf(InputKind.Email to true, InputKind.Text to false),
                    sampling =
                        Sampling(
                            touchMove = null,
                            touchMoveCallback = 250,
                            touchInteractions = mapOf(TouchInteraction.TouchStart to false),
                            scroll = 40,
                            input = InputSampling.Last,
                        ),
                ),
                WebOptions(maskInputOptions = mapOf("password" to true, "email" to false)),
            )
        assertEquals(
            """{"checkoutEveryNth":200,"checkoutEveryNms":60000,"maskAllInputs":false,""" +
                // rrweb's own keys are merged over the recorder's, key by key (rule 33).
                """"maskInputOptions":{"email":false,"text":false,"password":true},""" +
                """"sampling":{"mousemove":false,"mousemoveCallback":250,""" +
                """"mouseInteraction":{"TouchStart":false},"scroll":40,"input":"last"},""" +
                """"plugins":[{"name":"rrmobile/compose@1","options":{}}]}""",
            json(options),
        )
        assertEquals("function", kindOf(options, "errorHandler"))
    }

    @Test
    fun noTouchInteractionAtAllIsRrwebsFalse() {
        val options = WebRecording.rrwebOptions(RecordOptions(sampling = Sampling(touchInteraction = false)), WebOptions())
        assertTrue(json(options).contains(""""mouseInteraction":false"""))
    }

    @Test
    fun rrwebsOwnOptionsForTheHtmlAreHandedOverAsTheyAre() {
        val options =
            WebRecording.rrwebOptions(
                RecordOptions(),
                WebOptions(
                    blockClass = "private",
                    blockSelector = ".ad",
                    ignoreClass = "skip",
                    ignoreSelector = "[data-skip]",
                    maskTextClass = "secret",
                    maskTextSelector = ".iban",
                    slimDOMOptions = SlimDOMOptions.Custom(mapOf("script" to true)),
                    ignoreCSSAttributes = setOf("color", "width"),
                    inlineStylesheet = false,
                    recordDOM = true,
                    recordCrossOriginIframes = true,
                    recordAfter = RecordAfter.DOMContentLoaded,
                    userTriggeredOnInput = true,
                    collectFonts = true,
                    sampling = WebSampling(media = 800),
                ),
            )
        val text = json(options)
        for (part in listOf(
            """"blockClass":"private"""",
            """"blockSelector":".ad"""",
            """"ignoreClass":"skip"""",
            """"ignoreSelector":"[data-skip]"""",
            """"maskTextClass":"secret"""",
            """"maskTextSelector":".iban"""",
            """"slimDOMOptions":{"script":true}""",
            """"inlineStylesheet":false""",
            """"recordDOM":true""",
            """"recordCrossOriginIframes":true""",
            """"recordAfter":"DOMContentLoaded"""",
            """"userTriggeredOnInput":true""",
            """"collectFonts":true""",
            """"media":800""",
        )) {
            assertTrue(text.contains(part), part)
        }
        assertEquals("color,width", ignoredCss(options))
        // The plugin blocks Compose's own HTML under the same class as the page's rrweb (rule 54).
        assertEquals("private", pluginBlockClass(options))
    }

    @Test
    fun slimDomOptionsAreRrwebsAllAndTrue() {
        assertTrue(
            json(WebRecording.rrwebOptions(RecordOptions(), WebOptions(slimDOMOptions = SlimDOMOptions.All)))
                .contains(""""slimDOMOptions":"all""""),
        )
        assertTrue(
            json(WebRecording.rrwebOptions(RecordOptions(), WebOptions(slimDOMOptions = SlimDOMOptions.Common)))
                .contains(""""slimDOMOptions":true"""),
        )
    }
}

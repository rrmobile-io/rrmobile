package io.rrmobile.kmp

import io.rrmobile.kmp.internal.Native
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertSame
import kotlin.test.assertTrue
import io.rrmobile.android.Annotation as NativeAnnotation
import io.rrmobile.android.Event as NativeEvent
import io.rrmobile.android.InputKind as NativeInputKind
import io.rrmobile.android.InputSampling as NativeInputSampling
import io.rrmobile.android.RecordOptions as NativeRecordOptions
import io.rrmobile.android.TouchInteraction as NativeTouchInteraction
import io.rrmobile.android.ViewInfo as NativeViewInfo
import io.rrmobile.android.ViewKind as NativeViewKind

/** What this SDK hands to the Android SDK, and takes from it (feature spec 014, rules 2 and 5). */
@OptIn(RRMobileInternalApi::class)
class NativeTest {
    /** The Android SDK makes these itself; a test has no other way to one. */
    private fun nativeView(
        kind: NativeViewKind,
        inputKind: NativeInputKind?,
        isPassword: Boolean,
        identifier: String?,
    ): NativeViewInfo {
        val constructor = NativeViewInfo::class.java.declaredConstructors.first { it.parameterCount == 4 }
        constructor.isAccessible = true
        return constructor.newInstance(kind, inputKind, isPassword, identifier) as NativeViewInfo
    }

    @Test
    fun theDefaultsAreTheAndroidSdksDefaults() {
        val ours = Native.options(RecordOptions())
        val theirs = NativeRecordOptions()
        assertEquals(theirs.plugins, ours.plugins)
        assertNull(ours.errorHandler)
        assertEquals(theirs.checkoutEveryNth, ours.checkoutEveryNth)
        assertEquals(theirs.checkoutEveryNms, ours.checkoutEveryNms)
        assertEquals(theirs.maskAllInputs, ours.maskAllInputs)
        assertEquals(theirs.maskInputOptions, ours.maskInputOptions)
        assertNull(ours.maskInputFn)
        assertNull(ours.maskTextFn)
        assertNull(ours.transformImageUrlFn)
        assertEquals(theirs.maskTextKeywords, ours.maskTextKeywords)
        assertEquals(theirs.maskTextPatterns.map { it.pattern }, ours.maskTextPatterns.map { it.pattern })
        assertEquals(theirs.blockSelector, ours.blockSelector)
        assertEquals(theirs.ignoreSelector, ours.ignoreSelector)
        assertEquals(theirs.maskTextSelector, ours.maskTextSelector)
        assertEquals(theirs.includePii, ours.includePii)
        assertEquals(theirs.inlineIconSize, ours.inlineIconSize)
        assertEquals(theirs.maxInlineIconLength, ours.maxInlineIconLength)
        assertEquals(theirs.maxDrawingLength, ours.maxDrawingLength)
        assertNull(ours.emitExecutor)
        assertEquals(theirs.sampling.touchMove, ours.sampling.touchMove)
        assertEquals(theirs.sampling.touchMoveCallback, ours.sampling.touchMoveCallback)
        assertEquals(theirs.sampling.touchInteraction, ours.sampling.touchInteraction)
        assertEquals(theirs.sampling.touchInteractions, ours.sampling.touchInteractions)
        assertEquals(theirs.sampling.scroll, ours.sampling.scroll)
        assertEquals(theirs.sampling.input, ours.sampling.input)
        assertEquals(theirs.sampling.mutation, ours.sampling.mutation)
    }

    @Test
    fun everyOptionIsHandedOver() {
        val errors = ArrayList<Throwable>()
        val pattern = Regex("secret-\\d+")
        val selector = Regex("^card-")
        val options =
            RecordOptions {
                errorHandler = { errors.add(it) }
                checkoutEveryNth = 200
                checkoutEveryNms = 60_000
                maskAllInputs = false
                maskInputOptions = mapOf(InputKind.Email to true, InputKind.Search to false)
                maskTextKeywords = listOf("iban")
                maskTextPatterns = listOf(pattern)
                blockSelector = listOf("map", selector)
                ignoreSelector = listOf("note")
                maskTextSelector = listOf("name")
                includePii = true
                sampling =
                    Sampling {
                        touchMove = null
                        touchMoveCallback = 250
                        touchInteraction = false
                        touchInteractions = mapOf(TouchInteraction.Focus to false, TouchInteraction.TouchCancel to true)
                        scroll = 40
                        input = InputSampling.Last
                        mutation = 16
                    }
                inlineIconSize = 48
                maxInlineIconLength = 5_000
                maxDrawingLength = 6_000
            }
        val native = Native.options(options)
        native.errorHandler!!(IllegalStateException("x"))
        assertEquals(1, errors.size)
        assertEquals(200, native.checkoutEveryNth)
        assertEquals(60_000L, native.checkoutEveryNms)
        assertEquals(false, native.maskAllInputs)
        assertEquals(mapOf(NativeInputKind.Email to true, NativeInputKind.Search to false), native.maskInputOptions)
        assertEquals(listOf("iban"), native.maskTextKeywords)
        assertSame(pattern, native.maskTextPatterns.single())
        assertEquals(listOf<Any>("map", selector), native.blockSelector)
        assertEquals(listOf<Any>("note"), native.ignoreSelector)
        assertEquals(listOf<Any>("name"), native.maskTextSelector)
        assertTrue(native.includePii)
        assertNull(native.sampling.touchMove)
        assertEquals(250L, native.sampling.touchMoveCallback)
        assertEquals(false, native.sampling.touchInteraction)
        assertEquals(
            mapOf(NativeTouchInteraction.Focus to false, NativeTouchInteraction.TouchCancel to true),
            native.sampling.touchInteractions,
        )
        assertEquals(40L, native.sampling.scroll)
        assertEquals(NativeInputSampling.Last, native.sampling.input)
        assertEquals(16L, native.sampling.mutation)
        assertEquals(48, native.inlineIconSize)
        assertEquals(5_000, native.maxInlineIconLength)
        assertEquals(6_000, native.maxDrawingLength)
    }

    @Test
    fun everyKindAndInteractionHasItsNameInTheAndroidSdk() {
        // The values go over by name: a name that one SDK has and the other does not would throw.
        assertEquals(NativeInputKind.entries.map { it.name to it.key }, InputKind.entries.map { it.name to it.key })
        assertEquals(NativeTouchInteraction.entries.map { it.name to it.number }, TouchInteraction.entries.map { it.name to it.number })
        assertEquals(NativeInputSampling.entries.map { it.name }, InputSampling.entries.map { it.name })
        assertTrue(ViewKind.entries.map { it.name }.containsAll(NativeViewKind.entries.map { it.name }))
        Native.options(
            RecordOptions {
                maskInputOptions = InputKind.entries.associateWith { true }
                sampling = Sampling { touchInteractions = TouchInteraction.entries.associateWith { true } }
            },
        )
    }

    @Test
    fun theFunctionsAreKotlinCodeCalledWithWhatTheAndroidSdkSays() {
        val seen = ArrayList<ViewInfo>()
        val native =
            Native.options(
                RecordOptions {
                    maskInputFn = { text, view ->
                        seen.add(view)
                        "input:$text"
                    }
                    maskTextFn = { text, view ->
                        seen.add(view)
                        "text:$text"
                    }
                    transformImageUrlFn = { url, view ->
                        seen.add(view)
                        if (url.endsWith(".png")) null else "$url?small"
                    }
                },
            )
        assertEquals("input:a", native.maskInputFn!!("a", nativeView(NativeViewKind.Input, NativeInputKind.Email, false, "email")))
        assertEquals("text:b", native.maskTextFn!!("b", nativeView(NativeViewKind.Text, null, false, null)))
        assertEquals("c.jpg?small", native.transformImageUrlFn!!("c.jpg", nativeView(NativeViewKind.Image, null, false, "photo")))
        assertNull(native.transformImageUrlFn!!("c.png", nativeView(NativeViewKind.Input, null, true, null)))
        assertEquals(listOf(ViewKind.Input, ViewKind.Text, ViewKind.Image, ViewKind.Input), seen.map { it.kind })
        assertEquals(listOf(InputKind.Email, null, null, null), seen.map { it.inputKind })
        assertEquals(listOf(false, false, false, true), seen.map { it.isPassword })
        assertEquals(listOf("email", null, "photo", null), seen.map { it.identifier })
    }

    @Test
    fun anEventKeepsTheDataTheAndroidSdkMade() {
        val data = mapOf("source" to 2, "type" to 7)
        val event = Native.event(NativeEvent(3, data, 1765432100950))
        assertEquals(3, event.type)
        assertSame(data, event.data)
        assertEquals(1765432100950, event.timestamp)
    }

    @Test
    fun aPluginIsHandedOverWithItsObserverAndItsProcessor() {
        val plugin =
            RecordPlugin(
                name = "app/battery@1",
                options = mapOf("every" to 5),
                observer = { callback, _, options ->
                    callback(options);
                    { }
                },
                eventProcessor = { event -> Event(event.type, event.data + ("seen" to true), event.timestamp) },
            )
        val native = Native.options(RecordOptions { plugins = listOf(plugin) }).plugins.single()
        assertEquals("app/battery@1", native.name)
        assertEquals(mapOf("every" to 5), native.options)
        val processed = native.eventProcessor!!(NativeEvent(5, mapOf("tag" to "a"), 7))
        assertEquals(mapOf("tag" to "a", "seen" to true), processed.data)
        assertEquals(5 to 7L, processed.type to processed.timestamp)
        assertTrue(native.observer != null)
    }

    @Test
    fun annotationsAndWebViewOptionsGoOverAsTheyAre() {
        assertEquals("Paid", (Native.annotation(Annotation.TimelineMarker("Paid")) as NativeAnnotation.TimelineMarker).text)
        assertEquals("Hello", (Native.annotation(Annotation.Caption("Hello")) as NativeAnnotation.Caption).text)
        assertNull((Native.annotation(Annotation.Caption()) as NativeAnnotation.Caption).text)
        val web =
            Native.webView(
                WebViewOptions(setOf("https://help.example.com")) {
                    scriptUrl = "https://cdn.example.com/record.js"
                    scriptIntegrity = "sha384-x"
                    keepDataUrls = true
                },
            )
        assertEquals(setOf("https://help.example.com"), web.allowedOrigins)
        assertEquals("https://cdn.example.com/record.js", web.scriptUrl)
        assertEquals("sha384-x", web.scriptIntegrity)
        assertTrue(web.keepDataUrls)
        assertNull(Native.webView(WebViewOptions(emptySet())).scriptUrl)
    }
}

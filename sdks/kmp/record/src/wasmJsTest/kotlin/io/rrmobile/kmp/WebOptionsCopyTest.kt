package io.rrmobile.kmp

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull

/** A copy has every option: one that is left out of `copy` is lost here. */
class WebOptionsCopyTest {
    @Test
    fun aCopyHasEveryOption() {
        val options =
            WebOptions {
                blockClass = "blockClass"
                blockSelector = "blockSelector"
                ignoreClass = "ignoreClass"
                ignoreSelector = "ignoreSelector"
                maskTextClass = "maskTextClass"
                maskTextSelector = "maskTextSelector"
                maskInputOptions = mapOf("date" to true)
                slimDOMOptions = SlimDOMOptions.All
                ignoreCSSAttributes = setOf("color")
                inlineStylesheet = true
                recordDOM = true
                recordCrossOriginIframes = true
                recordAfter = RecordAfter.Load
                userTriggeredOnInput = true
                collectFonts = true
                sampling = WebSampling { media = 2 }
                eventProcessor = { event -> event }
            }
        val copy = options.copy { }
        assertEquals(options.blockClass, copy.blockClass)
        assertNotNull(copy.blockClass)
        assertEquals(options.blockSelector, copy.blockSelector)
        assertNotNull(copy.blockSelector)
        assertEquals(options.ignoreClass, copy.ignoreClass)
        assertNotNull(copy.ignoreClass)
        assertEquals(options.ignoreSelector, copy.ignoreSelector)
        assertNotNull(copy.ignoreSelector)
        assertEquals(options.maskTextClass, copy.maskTextClass)
        assertNotNull(copy.maskTextClass)
        assertEquals(options.maskTextSelector, copy.maskTextSelector)
        assertNotNull(copy.maskTextSelector)
        assertEquals(options.maskInputOptions, copy.maskInputOptions)
        assertNotNull(copy.maskInputOptions)
        assertEquals(options.slimDOMOptions, copy.slimDOMOptions)
        assertNotNull(copy.slimDOMOptions)
        assertEquals(options.ignoreCSSAttributes, copy.ignoreCSSAttributes)
        assertNotNull(copy.ignoreCSSAttributes)
        assertEquals(options.inlineStylesheet, copy.inlineStylesheet)
        assertNotNull(copy.inlineStylesheet)
        assertEquals(options.recordDOM, copy.recordDOM)
        assertNotNull(copy.recordDOM)
        assertEquals(options.recordCrossOriginIframes, copy.recordCrossOriginIframes)
        assertNotNull(copy.recordCrossOriginIframes)
        assertEquals(options.recordAfter, copy.recordAfter)
        assertNotNull(copy.recordAfter)
        assertEquals(options.userTriggeredOnInput, copy.userTriggeredOnInput)
        assertNotNull(copy.userTriggeredOnInput)
        assertEquals(options.collectFonts, copy.collectFonts)
        assertNotNull(copy.collectFonts)
        assertEquals(options.sampling, copy.sampling)
        assertNotNull(copy.sampling)
        assertEquals(options.eventProcessor, copy.eventProcessor)
        assertNotNull(copy.eventProcessor)
        assertEquals(2L, copy.sampling?.copy { }?.media)
    }
}

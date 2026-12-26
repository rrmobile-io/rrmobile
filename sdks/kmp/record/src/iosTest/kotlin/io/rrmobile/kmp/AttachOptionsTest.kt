package io.rrmobile.kmp

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull

/** A copy has every option: one that is left out of `copy` is lost here. */
class AttachOptionsTest {
    @Test
    fun aCopyHasEveryOption() {
        val options =
            AttachOptions {
                maskTextFn = { text, _ -> text }
                maskInputFn = { text, _ -> text }
                transformImageUrlFn = { url, _ -> url }
                plugins = listOf(RecordPlugin("shop/plan@1"))
                errorHandler = { }
            }
        val copy = options.copy { }
        assertNotNull(copy.maskTextFn)
        assertNotNull(copy.maskInputFn)
        assertNotNull(copy.transformImageUrlFn)
        assertNotNull(copy.errorHandler)
        assertEquals("shop/plan@1", copy.plugins.single().name)
    }
}

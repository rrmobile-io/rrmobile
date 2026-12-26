package io.rrmobile.android

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Options are written in a block (specs/platforms/android.md, "Options in Kotlin"). */
class OptionsBuilderTest {
    @Test
    fun `a block sets what it names and leaves the rest at the default`() {
        val options =
            RecordOptions {
                includePii = true
                blockSelector = listOf("account_map")
                sampling = Sampling { scroll = 150 }
            }
        assertTrue(options.includePii)
        assertEquals(listOf("account_map"), options.blockSelector)
        assertEquals(150L, options.sampling.scroll)
        assertEquals(100L, options.sampling.mutation)
        assertTrue(options.maskAllInputs)
        assertEquals(36, options.inlineIconSize)
        assertEquals(RecordOptions.DefaultMaskTextKeywords, options.maskTextKeywords)
    }

    @Test
    fun `a copy changes what its block names and not the options it came from`() {
        val options =
            RecordOptions {
                includePii = true
                errorHandler = { }
            }
        val copy = options.copy { inlineIconSize = 0 }
        assertEquals(0, copy.inlineIconSize)
        assertTrue(copy.includePii)
        assertNotNull(copy.errorHandler)
        assertEquals(36, options.inlineIconSize)
    }

    @Test
    fun `a builder that is used on does not change what it built`() {
        val builder = RecordOptions.Builder()
        val first = builder.build()
        builder.includePii = true
        assertFalse(first.includePii)
        assertTrue(builder.build().includePii)
    }

    @Test
    fun `every option can be set, reaches the options and stays in a copy`() {
        assertEveryOption(RecordOptions.Builder())
        assertEveryOption(Sampling.Builder())
        assertEveryOption(WebViewOptions.Builder(setOf("https://shop.example.com")), needed = setOf("AllowedOrigins"))
    }
}

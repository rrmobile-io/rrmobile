package io.rrmobile.kmp

import io.rrmobile.kmp.internal.checkedOptions
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertSame

@OptIn(RRMobileInternalApi::class)
class CheckedOptionsTest {
    @Test
    fun `a negative drawing limit is reported and the default used`() {
        val errors = ArrayList<String?>()
        val options =
            RecordOptions {
                maxDrawingLength = -1
                includePii = true
                errorHandler = { errors += it.message }
            }
        val used = checkedOptions(options)
        assertEquals(10_000, used.maxDrawingLength)
        assertEquals(true, used.includePii)
        assertEquals(listOf<String?>("Invalid value for maxDrawingLength; using the default"), errors)
        val none = RecordOptions { maxDrawingLength = 0 }
        assertSame(none, checkedOptions(none))
    }
}

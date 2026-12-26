package io.rrmobile.android

import io.rrmobile.android.internal.web.PageErrors
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/** What the app hears of the errors of a recorded page. */
class PageErrorsTest {
    private val errors = PageErrors()

    @Test
    fun oneErrorIsToldOnce() {
        assertEquals("broken", errors.next("broken"))
        assertNull(errors.next("broken"))
        errors.clear()
        assertEquals("broken", errors.next("broken"))
    }

    @Test
    fun aLongTextIsCut() {
        assertEquals("a".repeat(500), errors.next("a".repeat(500) + "b"))
        // The same error once it is cut.
        assertNull(errors.next("a".repeat(500) + "c"))
    }

    @Test
    fun anErrorWithoutATextStillCounts() {
        assertEquals("A recorded page reported an error", errors.next(null))
        assertNull(errors.next(""))
        assertNull(errors.next(7.0))
    }

    @Test
    fun aPageThatGoesOnFailingIsNotHeardForever() {
        assertEquals(50, (1..1_000).count { errors.next("error $it") != null })
        errors.clear()
        assertEquals("error 1", errors.next("error 1"))
    }
}

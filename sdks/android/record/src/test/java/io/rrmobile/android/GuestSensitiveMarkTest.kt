package io.rrmobile.android

import io.rrmobile.android.internal.GuestSensitiveMark
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Whose mark it is when Android says that a guest's view is sensitive (feature spec 012, rule 55). */
class GuestSensitiveMarkTest {
    private val mark = GuestSensitiveMark()

    @Test
    fun `a mark the guest speaks for hides nothing`() {
        assertFalse(mark.hides(marked = false, said = false, now = 1_000))
        // The guest's word is here before Android has the mark, and stays longer.
        assertFalse(mark.hides(marked = false, said = true, now = 1_100))
        assertFalse(mark.hides(marked = true, said = true, now = 1_200))
        assertFalse(mark.hides(marked = true, said = true, now = 90_000))
        assertFalse(mark.hides(marked = false, said = true, now = 90_100))
        assertFalse(mark.hides(marked = false, said = false, now = 90_200))
    }

    @Test
    fun `a mark that is here a moment before the guest's word hides until the word comes`() {
        assertTrue(mark.hides(marked = true, said = false, now = 1_000))
        assertFalse(mark.hides(marked = true, said = true, now = 1_100))
        // The word goes first, and the mark a moment later.
        assertFalse(mark.hides(marked = true, said = false, now = 5_000))
        assertFalse(mark.hides(marked = false, said = false, now = 5_100))
    }

    @Test
    fun `a mark of the app's hides also when the guest shows sensitive content later`() {
        assertTrue(mark.hides(marked = true, said = false, now = 1_000))
        assertTrue(mark.hides(marked = true, said = false, now = 3_000))
        assertTrue(mark.hides(marked = true, said = true, now = 3_100))
        assertTrue(mark.hides(marked = true, said = true, now = 60_000))
        // Until the app takes it off.
        assertFalse(mark.hides(marked = false, said = true, now = 60_100))
        assertFalse(mark.hides(marked = true, said = true, now = 60_200))
    }

    @Test
    fun `a mark that stays after the guest's word is gone is the app's`() {
        assertFalse(mark.hides(marked = true, said = true, now = 1_000))
        assertFalse(mark.hides(marked = true, said = false, now = 2_000))
        assertTrue(mark.hides(marked = true, said = false, now = 3_000))
        assertTrue(mark.hides(marked = true, said = true, now = 4_500))
    }

    @Test
    fun `a new recording waits for the guest's word again`() {
        assertTrue(mark.hides(marked = true, said = false, now = 1_000))
        assertTrue(mark.hides(marked = true, said = false, now = 9_000))
        mark.reset()
        assertFalse(mark.hides(marked = true, said = true, now = 9_100))
    }
}

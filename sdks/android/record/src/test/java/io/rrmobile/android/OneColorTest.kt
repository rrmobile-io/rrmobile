package io.rrmobile.android

import io.rrmobile.android.internal.drawing.OneColor
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The rules of a small one-color picture that need no device (feature spec 005, rules 11, 13 and 14). */
class OneColorTest {
    private fun argb(
        alpha: Int,
        red: Int,
        green: Int,
        blue: Int,
    ): Int = (alpha shl 24) or (red shl 16) or (green shl 8) or blue

    @Test
    fun onePictureInOneColor() {
        // An edge that fades out keeps its color: only the transparency changes.
        val pixels = intArrayOf(0, argb(255, 0x20, 0x40, 0x60), argb(128, 0x20, 0x40, 0x60), argb(3, 0x20, 0x40, 0x60), 0)
        assertEquals(argb(255, 0x20, 0x40, 0x60), OneColor.of(pixels))
        // A picture that is never fully opaque has the color of its most opaque pixel.
        assertEquals(argb(255, 0xFF, 0, 0), OneColor.of(intArrayOf(argb(100, 0xFF, 0, 0), argb(40, 0xFF, 0, 0))))
    }

    @Test
    fun theRoundingOfAFaintPixelIsAllowed() {
        // Android keeps a pixel with its transparency multiplied in. Taken out again, the color of a
        // faint pixel is far off: at a transparency of 3 a step is 85 levels of each channel.
        val faint = argb(3, 0x55, 0x55, 0xAA)
        assertEquals(argb(255, 0x20, 0x40, 0x60), OneColor.of(intArrayOf(argb(255, 0x20, 0x40, 0x60), faint)))
        // An opaque pixel may be off by the smallest rounding, and no more.
        assertEquals(argb(255, 0x20, 0x40, 0x60), OneColor.of(intArrayOf(argb(255, 0x20, 0x40, 0x60), argb(255, 0x22, 0x3E, 0x60))))
        assertNull(OneColor.of(intArrayOf(argb(255, 0x20, 0x40, 0x60), argb(255, 0x23, 0x40, 0x60))))
        assertNull(OneColor.of(intArrayOf(argb(255, 0x20, 0x40, 0x60), argb(128, 0x26, 0x40, 0x60))))
    }

    @Test
    fun twoColorsOrNone() {
        assertNull(OneColor.of(intArrayOf(argb(255, 0xFF, 0, 0), argb(255, 0, 0, 0xFF))))
        // Where two colors meet, the pixels between are of neither.
        assertNull(OneColor.of(intArrayOf(argb(255, 0xFF, 0, 0), argb(255, 0x80, 0, 0x80))))
        assertNull(OneColor.of(intArrayOf(0, 0, 0)))
        assertNull(OneColor.of(IntArray(0)))
    }

    @Test
    fun thePngHoldsTheOneColorAndTheTransparency() {
        val pixels = intArrayOf(0, argb(255, 0x21, 0x40, 0x60), argb(3, 0x55, 0x55, 0xAA), 0x00123456)
        OneColor.paint(pixels, argb(255, 0x20, 0x40, 0x60))
        assertArrayEquals(intArrayOf(0, argb(255, 0x20, 0x40, 0x60), argb(3, 0x20, 0x40, 0x60), 0), pixels)
        assertArrayEquals(byteArrayOf(0, 255.toByte(), 3, 0), OneColor.alphas(pixels))
    }

    @Test
    fun theLimitIsInPointsAsDrawn() {
        // 36 points at 2.625 pixels a point are 94.5 pixels: a view rounds that to 95.
        assertTrue(OneColor.fits(95f, 95f, 36, 2.625f))
        assertTrue(OneColor.fits(63f, 20f, 36, 2.625f))
        assertFalse(OneColor.fits(105f, 20f, 36, 2.625f))
        assertFalse(OneColor.fits(20f, 105f, 36, 2.625f))
        assertTrue(OneColor.fits(105f, 105f, 40, 2.625f))
        // 0 turns it off.
        assertFalse(OneColor.fits(1f, 1f, 0, 2.625f))
        assertFalse(OneColor.fits(0f, 10f, 36, 2.625f))
    }

    @Test
    fun thePngIsAsLargeAsDrawnAndNeverLarger() {
        assertEquals(Pair(63, 63), OneColor.size(63f, 63f, 95))
        assertEquals(Pair(63, 32), OneColor.size(63.2f, 31.6f, 95))
        // Never more than the most a side, and never scaled up.
        assertEquals(Pair(95, 48), OneColor.size(190f, 96f, 95))
        assertEquals(Pair(1, 1), OneColor.size(0.2f, 0.3f, 95))
    }
}

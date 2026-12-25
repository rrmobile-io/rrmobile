package io.rrmobile.android

import io.rrmobile.android.internal.PaintGradient
import io.rrmobile.android.internal.PaintGradients
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * How the gradient of a paint's shader is read and written (feature spec 007, rule 43), without
 * a device: the fields of each Android version's shader classes, as classes of the
 * same layout, and the gradient as the format writes it.
 */
class PaintGradientTest {
    // The fields of LinearGradient and RadialGradient from Android 7 to 9.
    @Suppress("unused")
    private class OldLinear(
        colors: IntArray?,
        positions: FloatArray?,
        color0: Int = 0,
        color1: Int = 0,
    ) {
        private val mX0 = 1f
        private val mY0 = 2f
        private val mX1 = 3f
        private val mY1 = 4f
        private val mColors: IntArray? = colors
        private val mPositions: FloatArray? = positions
        private val mColor0: Int = color0
        private val mColor1: Int = color1
    }

    @Suppress("unused")
    private class OldRadial(
        colors: IntArray?,
        center: Int = 0,
        edge: Int = 0,
    ) {
        private val mX = 5f
        private val mY = 6f
        private val mRadius = 7f
        private val mColors: IntArray? = colors
        private val mPositions: FloatArray? = null
        private val mCenterColor: Int = center
        private val mEdgeColor: Int = edge
    }

    // From Android 10 on the colors are longs. Android 12 adds where a radial gradient starts.
    @Suppress("unused")
    private class NewLinear(
        colors: LongArray,
    ) {
        private val mX0 = 1f
        private val mY0 = 2f
        private val mX1 = 3f
        private val mY1 = 4f
        private val mPositions: FloatArray? = floatArrayOf(0f, 0.4f, 0.2f)
        private val mColors: IntArray? = null
        private val mColor0 = 0
        private val mColor1 = 0
        private val mColorLongs: LongArray = colors
    }

    @Suppress("unused")
    private class NewRadial(
        focalX: Float,
        focalRadius: Float,
    ) {
        private val mX = 5f
        private val mY = 6f
        private val mRadius = 7f
        private val mPositions: FloatArray? = null
        private val mFocalX = focalX
        private val mFocalY = 6f
        private val mFocalRadius = focalRadius
        private val mColorLongs = longArrayOf(srgb(RED), srgb(BLUE))
    }

    /** What an app sees of a linear gradient on Android 17: Android hides every other field. */
    @Suppress("unused")
    private class Hidden {
        private val mColors: IntArray? = null
        private val mColor0 = 0
    }

    private fun read(
        target: Any,
        longs: Boolean,
        focal: Boolean = false,
    ): PaintGradient? = PaintGradients.Layout.of(target.javaClass, longs, focal)?.read(target) { (it ushr 32).toInt() }

    @Test
    fun theIntColorsOfAndroid7To9() {
        val listed = read(OldLinear(intArrayOf(RED, GREEN, BLUE), floatArrayOf(0f, 0.25f, 1f)), longs = false)!!
        assertEquals(PaintGradient.LINEAR, listed.kind)
        assertArrayEquals(intArrayOf(RED, GREEN, BLUE), listed.colors)
        assertArrayEquals(floatArrayOf(0f, 0.25f, 1f), listed.offsets, 0f)
        assertEquals(listOf(1f, 2f, 3f, 4f), listOf(listed.x0, listed.y0, listed.x1, listed.y1))
        // Two colors made with the constructor of two are in fields of their own, spread evenly.
        val two = read(OldLinear(null, null, RED, BLUE), longs = false)!!
        assertArrayEquals(intArrayOf(RED, BLUE), two.colors)
        assertArrayEquals(floatArrayOf(0f, 1f), two.offsets, 0f)
        val radial = read(OldRadial(null, RED, BLUE), longs = false)!!
        assertEquals(PaintGradient.RADIAL, radial.kind)
        assertArrayEquals(intArrayOf(RED, BLUE), radial.colors)
        assertEquals(listOf(5f, 6f, 7f), listOf(radial.x0, radial.y0, radial.radius))
    }

    @Test
    fun theLongColorsOfAndroid10On() {
        val linear = read(NewLinear(longArrayOf(srgb(RED), srgb(GREEN), srgb(BLUE))), longs = true)!!
        assertArrayEquals(intArrayOf(RED, GREEN, BLUE), linear.colors)
        // Android draws a position that goes back at the one before it.
        assertArrayEquals(floatArrayOf(0f, 0.4f, 0.4f), linear.offsets, 0f)
        // The int fields Android 10 still declares are never read as colors.
        assertNull(read(OldLinear(intArrayOf(RED, BLUE), null), longs = true))
        val plain = read(NewRadial(focalX = 5f, focalRadius = 0f), longs = true, focal = true)!!
        assertEquals(PaintGradient.RADIAL, plain.kind)
        // A radial gradient that starts from another point is not one the format has: only its first color is kept.
        val twoCircles = read(NewRadial(focalX = 1f, focalRadius = 0f), longs = true, focal = true)!!
        assertEquals(PaintGradient.OTHER, twoCircles.kind)
        assertEquals(RED, twoCircles.first)
        assertNull(twoCircles.format(0f, 0f, 10f, 10f, 1f))
        assertEquals(PaintGradient.OTHER, read(NewRadial(focalX = 5f, focalRadius = 2f), longs = true, focal = true)!!.kind)
        // Without the fields of where it starts, Android 12 cannot tell.
        assertNull(read(OldRadial(null, RED, BLUE), longs = true, focal = true))
    }

    @Test
    fun aHiddenFieldIsAShaderThatCannotBeRead() {
        assertNull(PaintGradients.Layout.of(Hidden::class.java, longColors = true, focal = true))
        assertNull(PaintGradients.Layout.of(Hidden::class.java, longColors = false, focal = false))
        // Colors that are not there, or only one, are no gradient.
        assertNull(read(OldLinear(intArrayOf(RED), null), longs = false))
        assertNull(read(OldLinear(intArrayOf(RED, BLUE), floatArrayOf(0f, 0.5f, 1f)), longs = false))
    }

    @Test
    fun theGradientAsTheFormatWritesIt() {
        // Spread over a part of a box 200 pixels wide and 50 high, at 2 pixels a point.
        val linear = PaintGradient(PaintGradient.LINEAR, intArrayOf(RED, 0x800000FF.toInt()), floatArrayOf(0f, 1f), 0f, 0f, 150f, 0f)
        assertEquals(
            mapOf(
                "type" to "linear",
                "stops" to listOf(mapOf("offset" to 0f, "color" to "#ff0000"), mapOf("offset" to 1f, "color" to "#0000ff80")),
                "from" to listOf(0f, 0f),
                "to" to listOf(0.75f, 0f),
            ),
            linear.format(0f, 0f, 200f, 50f, 2f),
        )
        // A box that starts elsewhere in the paint's space, and a gradient that reaches past it.
        assertEquals(listOf(-0.5f, 0f), linear.format(100f, 0f, 200f, 50f, 2f)!!["from"])
        // The radius is in points.
        val radial = PaintGradient(PaintGradient.RADIAL, intArrayOf(RED, BLUE), floatArrayOf(0f, 1f), 100f, 25f, radius = 40f)
        val written = radial.format(0f, 0f, 200f, 50f, 2f)!!
        assertEquals(listOf(0.5f, 0.5f), written["center"])
        assertEquals(20f, written["radius"])
        // Faded as the text's color is: every color keeps its own and loses half.
        assertEquals(0x80FF0000.toInt(), linear.faded(0.5f).colors[0])
        assertEquals(0x400000FF, linear.faded(0.5f).colors[1])
        assertNull(linear.format(0f, 0f, 0f, 50f, 2f))
        assertNotNull(linear.format(0f, 0f, 1f, 1f, 1f))
    }

    private companion object {
        /** An sRGB color long, as `Color.pack` makes one: the int in the upper half, and no color space. */
        fun srgb(color: Int): Long = (color.toLong() and 0xFFFFFFFFL) shl 32

        const val RED = 0xFFFF0000.toInt()
        const val GREEN = 0xFF00FF00.toInt()
        const val BLUE = 0xFF0000FF.toInt()
    }
}

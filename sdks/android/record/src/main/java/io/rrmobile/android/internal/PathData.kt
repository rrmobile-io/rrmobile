package io.rrmobile.android.internal

/**
 * How path data and colors are written, for every reader that writes a drawing
 * (specs/format/wireframes.md#drawings). It knows nothing about a toolkit.
 */
@RRMobileInternalApi
public object PathData {
    /** Path data longer than this in all, clips included, leaves the drawing out. */
    public const val MAX: Int = 10_000

    private val DIGITS = "0123456789abcdef".toCharArray()

    /** A number rounded to two decimal places, without a trailing zero or a fraction it does not need. */
    public fun number(
        out: StringBuilder,
        value: Float,
    ) {
        if (value.isNaN() || value.isInfinite()) {
            out.append('0')
            return
        }
        var hundredths = Math.round(value * 100.0)
        if (hundredths < 0) {
            out.append('-')
            hundredths = -hundredths
        }
        out.append(hundredths / 100)
        val fraction = (hundredths % 100).toInt()
        if (fraction != 0) {
            out.append('.').append(fraction / 10)
            if (fraction % 10 != 0) out.append(fraction % 10)
        }
    }

    /** `#rrggbb`, or `#rrggbbaa` when [alpha], from 0 to 255, is below 255. The alpha of [color] itself is not used. */
    public fun hex(
        color: Int,
        alpha: Int,
    ): String {
        val out = CharArray(if (alpha == 255) 7 else 9)
        out[0] = '#'
        for (i in 0 until 6) out[1 + i] = DIGITS[(color shr (20 - 4 * i)) and 0xF]
        if (alpha != 255) {
            out[7] = DIGITS[(alpha shr 4) and 0xF]
            out[8] = DIGITS[alpha and 0xF]
        }
        return String(out)
    }

    /** An Android color with its own alpha as `#rrggbb` or `#rrggbbaa`. */
    public fun hex(color: Int): String = hex(color, color ushr 24)

    // Adding zero turns −0 into 0.
    public fun round2(value: Float): Float = Math.round(value * 100f) / 100f + 0f

    public fun round4(value: Float): Float = Math.round(value * 10000f) / 10000f + 0f
}

package io.rrmobile.android.internal.drawing

import android.graphics.BlendMode
import android.graphics.BlendModeColorFilter
import android.graphics.ColorFilter
import android.graphics.PorterDuff
import android.graphics.PorterDuffColorFilter
import android.os.Build
import androidx.annotation.RequiresApi
import java.lang.reflect.Method

/**
 * What a color filter makes of a color. Android tints a drawable with a color filter on its
 * paint: the tint's color and a blend mode, almost always "the tint where the shape is".
 */
internal object Tints {
    private var colorOf: Method? = null
    private var modeOf: Method? = null
    private var looked = false

    /**
     * [color] as [filter] draws it. Null when the filter is a tint whose color cannot be read.
     * A filter of any other kind, such as a color matrix, is left out: the color stays.
     */
    fun apply(
        filter: ColorFilter,
        color: Int,
    ): Int? {
        if (Build.VERSION.SDK_INT >= 29 && filter is BlendModeColorFilter) return blended(filter, color)
        if (filter is PorterDuffColorFilter) {
            val tint = porterDuffColor(filter) ?: return null
            // Where the mode cannot be read it is taken to be the one a tint has by default.
            return when (porterDuffMode(filter) ?: PorterDuff.Mode.SRC_IN) {
                PorterDuff.Mode.SRC_IN -> srcIn(tint, color)
                PorterDuff.Mode.SRC_ATOP -> srcAtop(tint, color)
                PorterDuff.Mode.SRC -> tint
                PorterDuff.Mode.SRC_OVER -> srcOver(tint, color)
                PorterDuff.Mode.MULTIPLY -> modulate(tint, color)
                else -> color
            }
        }
        return color
    }

    // No `when` over BlendMode here: Kotlin would keep its table in a class that the
    // PorterDuff branch loads too, on Android versions that have no BlendMode.
    @RequiresApi(29)
    private fun blended(
        filter: BlendModeColorFilter,
        color: Int,
    ): Int {
        val mode = filter.mode
        val tint = filter.color
        return if (mode == BlendMode.SRC_IN) {
            srcIn(tint, color)
        } else if (mode == BlendMode.SRC_ATOP) {
            srcAtop(tint, color)
        } else if (mode == BlendMode.SRC) {
            tint
        } else if (mode == BlendMode.SRC_OVER) {
            srcOver(tint, color)
        } else if (mode == BlendMode.MODULATE) {
            modulate(tint, color)
        } else {
            color
        }
    }

    /** The tint where the shape is: the tint's color, as see-through as the two together. */
    fun srcIn(
        tint: Int,
        color: Int,
    ): Int = (tint and 0xFFFFFF) or (((tint ushr 24) * (color ushr 24) + 127) / 255 shl 24)

    /** The tint over the shape, as see-through as the shape. */
    fun srcAtop(
        tint: Int,
        color: Int,
    ): Int {
        val t = (tint ushr 24) / 255f

        fun mix(shift: Int): Int = Math.round(((tint shr shift) and 0xFF) * t + ((color shr shift) and 0xFF) * (1f - t)).coerceIn(0, 255)
        return ((color ushr 24) shl 24) or (mix(16) shl 16) or (mix(8) shl 8) or mix(0)
    }

    fun srcOver(
        tint: Int,
        color: Int,
    ): Int {
        val t = (tint ushr 24) / 255f
        val c = (color ushr 24) / 255f
        val a = t + c * (1f - t)
        if (a <= 0f) return 0

        fun mix(shift: Int): Int =
            Math.round((((tint shr shift) and 0xFF) * t + ((color shr shift) and 0xFF) * c * (1f - t)) / a).coerceIn(0, 255)
        return (Math.round(a * 255f).coerceIn(0, 255) shl 24) or (mix(16) shl 16) or (mix(8) shl 8) or mix(0)
    }

    fun modulate(
        tint: Int,
        color: Int,
    ): Int {
        fun mix(shift: Int): Int = (((tint ushr shift) and 0xFF) * ((color ushr shift) and 0xFF) + 127) / 255
        return (mix(24) shl 24) or (mix(16) shl 16) or (mix(8) shl 8) or mix(0)
    }

    /**
     * The color of a PorterDuffColorFilter. The class has kept `getColor()` and `getMode()` since
     * Android 5, but not as part of the SDK, so they are looked up by name, once. Where Android
     * does not hand them out, a tint of this kind cannot be read.
     */
    private fun porterDuffColor(filter: PorterDuffColorFilter): Int? {
        look()
        return try {
            colorOf?.invoke(filter) as? Int
        } catch (_: Throwable) {
            null
        }
    }

    private fun porterDuffMode(filter: PorterDuffColorFilter): PorterDuff.Mode? =
        try {
            modeOf?.invoke(filter) as? PorterDuff.Mode
        } catch (_: Throwable) {
            null
        }

    private fun look() {
        if (looked) return
        looked = true
        colorOf =
            try {
                PorterDuffColorFilter::class.java.getMethod("getColor")
            } catch (_: Throwable) {
                null
            }
        modeOf =
            try {
                PorterDuffColorFilter::class.java.getMethod("getMode")
            } catch (_: Throwable) {
                null
            }
    }
}

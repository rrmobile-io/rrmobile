package io.rrmobile.android.compose.internal.style

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.colorspace.ColorSpaces
import androidx.compose.ui.graphics.isSpecified

/** `#rrggbb`, or `#rrggbbaa` when partly transparent. Null for no color, and for a fully transparent one unless asked to keep it. */
internal fun hex(
    color: Color,
    alpha: Float,
    keepTransparent: Boolean = false,
): String? {
    if (!color.isSpecified) return null
    val srgb = color.convert(ColorSpaces.Srgb)
    val a = Math.round(srgb.alpha * alpha * 255f).coerceIn(0, 255)
    if (a == 0 && !keepTransparent) return null
    val r = Math.round(srgb.red * 255f).coerceIn(0, 255)
    val g = Math.round(srgb.green * 255f).coerceIn(0, 255)
    val b = Math.round(srgb.blue * 255f).coerceIn(0, 255)
    return if (a == 255) String.format("#%02x%02x%02x", r, g, b) else String.format("#%02x%02x%02x%02x", r, g, b, a)
}

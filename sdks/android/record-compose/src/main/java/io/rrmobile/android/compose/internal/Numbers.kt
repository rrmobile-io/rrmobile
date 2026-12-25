package io.rrmobile.android.compose.internal

/** Rounded to one decimal place. */
internal fun round1(value: Float): Float = Math.round(value * 10f) / 10f

/** Rounded to two decimal places. */
internal fun round2(value: Float): Float = Math.round(value * 100f) / 100f

/** Rounded to three decimal places. */
internal fun round3(value: Float): Float = Math.round(value * 1000f) / 1000f

/** Pixels to points, rounded to one decimal place. [density] is how many pixels a point has. */
internal fun toPoints(
    pixels: Float,
    density: Float,
): Float = Math.round(pixels / density * 10f) / 10f

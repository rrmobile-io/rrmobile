package io.rrmobile.android.internal

/** Pixels to points, rounded to one decimal place, as the format has every length. */
internal fun toPoints(
    pixels: Float,
    density: Float,
): Float = Math.round(pixels / density * 10f) / 10f

internal fun round1(value: Float): Float = Math.round(value * 10f) / 10f

/** Letter spacing is added at every letter, so it keeps two decimal places. */
internal fun round2(value: Float): Float = Math.round(value * 100f) / 100f

internal fun round3(value: Float): Float = Math.round(value * 1000f) / 1000f

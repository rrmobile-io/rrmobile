package io.rrmobile.kmp.compose.internal.drawing

/** The format's limit for the path data of one drawing. */
internal const val MAX_PATH_DATA = 10_000

internal fun round4(value: Float): Double = kotlin.math.round(value.toDouble() * 10000) / 10000

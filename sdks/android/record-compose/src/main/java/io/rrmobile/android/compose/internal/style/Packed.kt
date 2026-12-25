package io.rrmobile.android.compose.internal.style

/** Compose packs two floats into one long for offsets and transform origins. */
internal object Packed {
    fun x(value: Long): Float = Float.fromBits((value shr 32).toInt())

    fun y(value: Long): Float = Float.fromBits((value and 0xFFFFFFFFL).toInt())
}

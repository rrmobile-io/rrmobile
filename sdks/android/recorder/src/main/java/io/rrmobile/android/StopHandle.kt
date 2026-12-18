package io.rrmobile.android

/** Returned by [RRMobile.record]. Calling it stops that recording; a second call does nothing. */
class StopHandle internal constructor(private val onStop: () -> Unit) {
    operator fun invoke() = onStop()
}

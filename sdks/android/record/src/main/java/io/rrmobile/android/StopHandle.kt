package io.rrmobile.android

/** Returned by [RRMobile.record]. Calling it stops that recording; a second call does nothing. */
public class StopHandle internal constructor(
    private val onStop: () -> Unit,
) {
    public operator fun invoke(): Unit = onStop()
}

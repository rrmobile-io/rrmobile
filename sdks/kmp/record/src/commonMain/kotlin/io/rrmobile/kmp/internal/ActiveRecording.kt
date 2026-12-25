package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import kotlinx.coroutines.flow.MutableStateFlow

/** The recording the common calls reach, on a target where this SDK makes the recording itself. */
@RRMobileInternalApi
public object ActiveRecording {
    private val state = MutableStateFlow<RecordingSession?>(null)

    public val current: RecordingSession? get() = state.value

    /** Makes [session] the active recording. False when another one is active. */
    public fun begin(session: RecordingSession): Boolean = state.compareAndSet(null, session)

    public fun end(session: RecordingSession) {
        state.compareAndSet(session, null)
    }
}

package io.rrmobile.kmp.internal

import io.rrmobile.kmp.RRMobileInternalApi
import io.rrmobile.kmp.RecordOptions
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow

/** A recording that takes the readings of this SDK's Compose reader. */
@RRMobileInternalApi
public interface ReaderHost {
    public val options: RecordOptions

    /** A new reading of the screen. The reader does not touch the reading after this call. */
    public fun onReading(reading: Reading)

    /** Something failed while the screen was read. */
    public fun onReaderError(error: Throwable)

    /** A pointer was pressed, released or moved, on a target where this SDK sees the pointers itself. */
    public fun onPointer(sample: PointerSample) {}
}

/**
 * How the artifact `record-compose` reaches a recording that `record` started, with no Compose in
 * `record` (specs/platforms/kmp.md, "Name and package", rule 9). Nothing registers itself
 * when the app starts: the root composable looks here while it is on screen.
 */
@RRMobileInternalApi
public object RecorderBridge {
    private val hostState = MutableStateFlow<ReaderHost?>(null)
    private val rootState = MutableStateFlow(0)
    private val requestState = MutableStateFlow(0)

    /** The recording that wants readings, or `null` while there is none. */
    public val host: StateFlow<ReaderHost?> get() = hostState

    /** How many root composables are on screen. */
    public val roots: StateFlow<Int> get() = rootState

    /** Grows each time a recording asks for a reading now, such as for a full snapshot. */
    public val readRequests: StateFlow<Int> get() = requestState

    public fun setHost(host: ReaderHost?) {
        hostState.value = host
    }

    public fun rootEntered() {
        rootState.value += 1
    }

    public fun rootLeft() {
        rootState.value -= 1
    }

    public fun requestReading() {
        requestState.value += 1
    }
}

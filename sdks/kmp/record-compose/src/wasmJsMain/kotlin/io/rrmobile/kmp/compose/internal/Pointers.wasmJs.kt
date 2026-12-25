package io.rrmobile.kmp.compose.internal

import io.rrmobile.kmp.internal.ReaderHost

/** Not this SDK's on this target (specs/platforms/kmp.md, "Touches and the mouse"). */
internal actual fun watchPointers(
    state: RootState,
    host: ReaderHost,
): () -> Unit = {}

package io.rrmobile.kmp.compose.internal

import androidx.compose.runtime.Composable
import androidx.compose.ui.layout.LayoutInfo
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.RecorderBridge
import kotlinx.coroutines.flow.Flow

/** No other SDK reads a native view on this target: the node is a placeholder. */
internal actual fun nativeViewOf(info: LayoutInfo): Any? = null

internal actual val SIZE_STARTS_A_SNAPSHOT: Boolean = true

/** Each root composable numbers its own wireframes: one recording shows one of them. */
internal actual fun idSource(): IdSource = IdSource()

/** The recording that this SDK started, which every root composable reads for. */
internal actual fun readerHosts(state: RootState): Flow<ReaderHost?> = RecorderBridge.host

@Composable
internal actual fun platformView(): Any? = null

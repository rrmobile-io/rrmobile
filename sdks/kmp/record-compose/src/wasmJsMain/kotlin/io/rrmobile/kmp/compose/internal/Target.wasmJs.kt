@file:OptIn(ExperimentalWasmJsInterop::class)

package io.rrmobile.kmp.compose.internal

import androidx.compose.runtime.Composable
import androidx.compose.runtime.ProvidableCompositionLocal
import androidx.compose.runtime.remember
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.window.ComposeWindow
import androidx.compose.ui.window.LocalComposeWindow
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.WebCanvas
import io.rrmobile.kmp.internal.WebRecording
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.channelFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.conflate
import kotlinx.coroutines.flow.first
import kotlin.js.ExperimentalWasmJsInterop
import kotlin.js.JsAny

// On the web rrweb records the page, and each Compose canvas is a guest of its recording (feature
// spec 015). This file is that guest's side for one root composable: it finds the canvas the
// composable draws on, and joins with it while the app is attached.

/** No other SDK reads a native view on this target: the node is a placeholder. */
internal actual fun nativeViewOf(info: LayoutInfo): Any? = null

internal actual val SIZE_STARTS_A_SNAPSHOT: Boolean = true

/** Each root composable numbers its own wireframes: each canvas is a guest with node IDs of its own. */
internal actual fun idSource(): IdSource = IdSource()

/** The canvas element that a root composable draws on. */
internal class CanvasOf(
    val element: JsAny,
)

/**
 * The canvas of the `ComposeViewport` this composable is in. A page may hold more than one, and
 * each is recorded in its own place.
 *
 * Compose keeps the canvas in declarations it marks `internal` (feature spec 013, rule 3):
 * `LocalComposeWindow` and `ComposeWindow.htmlCanvas`, as of Compose Multiplatform 1.13.0. In a
 * release that has neither, the answer is null, and the first Compose canvas of the page is taken.
 */
@Composable
internal actual fun platformView(): Any? {
    val local = windowLocal() ?: return null
    val window = local.current
    return remember(window) { canvasOf(window) }
}

private fun windowLocal(): ProvidableCompositionLocal<ComposeWindow?>? =
    try {
        LocalComposeWindow
    } catch (_: Throwable) {
        null
    }

private fun canvasOf(window: ComposeWindow?): CanvasOf? =
    try {
        window?.htmlCanvas?.let { CanvasOf(it) }
    } catch (_: Throwable) {
        null
    }

/**
 * Joins rrweb's recording with this root composable's canvas while the app is attached, and gives
 * the recording that takes its readings while an rrweb runs that can show them.
 */
internal actual fun readerHosts(state: RootState): Flow<ReaderHost?> =
    channelFlow {
        WebRecording.attachment.collectLatest { attachment ->
            send(null)
            if (attachment == null) return@collectLatest
            val element = (state.platformView as? CanvasOf)?.element
            var joined: WebCanvas? = null
            try {
                // One canvas is one guest. A second root composable on the same canvas waits until the first one left.
                attachment.released.first { attachment.canvas(element)?.also { joined = it } != null }
                joined?.host?.collect { send(it) }
            } finally {
                joined?.leave()
            }
        }
    }.conflate()

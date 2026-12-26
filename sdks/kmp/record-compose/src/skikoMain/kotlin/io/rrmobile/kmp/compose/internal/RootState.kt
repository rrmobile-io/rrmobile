package io.rrmobile.kmp.compose.internal

import androidx.compose.runtime.snapshots.Snapshot
import androidx.compose.runtime.tooling.CompositionData
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.layout.LayoutInfo
import androidx.compose.ui.node.ModifierNodeElement
import androidx.compose.ui.node.requireDensity
import io.rrmobile.kmp.internal.Privacy
import io.rrmobile.kmp.internal.ReaderHost
import io.rrmobile.kmp.internal.Reading
import io.rrmobile.kmp.internal.RecorderBridge
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.drop
import kotlinx.coroutines.launch
import kotlin.time.TimeSource

/** The name the window gives the screen, where the platform has one. */
internal expect fun windowTitle(): String

/**
 * Hands the pointers of the screen that [state] reads to [host], on a target where this SDK
 * sees them itself: the desktop. Returns what ends it.
 */
internal expect fun watchPointers(
    state: RootState,
    host: ReaderHost,
): () -> Unit

/** What one root composable keeps: where its tree is, and the loop that reads it while a recording wants readings. */
internal class RootState(
    given: MutableSet<CompositionData>?,
) {
    val roots = Roots(given)
    private val reader = Reader(roots, idSource())

    /** What the platform shows this root composable in, where the target needs it. */
    var platformView: Any? = null
    private var anchor: Modifier.Node? = null

    /** `null` until the first reading finds out whether Compose's internal declarations can be used. */
    private var full: Boolean? = null

    val element: Modifier = Element()

    /** Where the trees of the last reading are on the screen now, in points, the root wireframe's first. */
    fun frames(): List<Rect>? = if (anchor == null) null else reader.frames()

    private inner class Element : ModifierNodeElement<Anchor>() {
        override fun create(): Anchor = Anchor()

        override fun update(node: Anchor) {}

        override fun hashCode(): Int = 1

        override fun equals(other: Any?): Boolean = other === this
    }

    /** A modifier node that does nothing: it is where the reader starts from. */
    private inner class Anchor : Modifier.Node() {
        override fun onAttach() {
            anchor = this
        }

        override fun onDetach() {
            if (anchor === this) anchor = null
        }
    }

    /** Reads while a recording wants readings. Runs on the thread that runs Compose, for as long as the root is on screen. */
    suspend fun run() {
        readerHosts(this).collectLatest { host ->
            if (host != null) coroutineScope { readFor(host) }
        }
    }

    private suspend fun readFor(host: ReaderHost) =
        coroutineScope {
            val privacy = Privacy(host.options)
            privacy.onError = host::onReaderError
            val interval =
                host.options.sampling.mutation
                    .coerceAtLeast(0)
            // Compose says when state changed. Nothing is read while nothing changes: there is no loop per frame.
            val changed = Channel<Unit>(Channel.CONFLATED)
            val observer = Snapshot.registerApplyObserver { _, _ -> changed.trySend(Unit) }
            val asked = launch { RecorderBridge.readRequests.drop(1).collect { changed.trySend(Unit) } }
            val pointers = watchPointers(this@RootState, host)
            try {
                changed.trySend(Unit)
                var lastRead = TimeSource.Monotonic.markNow()
                // True when the next reading does not wait for `sampling.mutation`: the first one, and the
                // ones that follow a reading that could not be handed over when the recording began.
                var soon = true
                var settled: Pair<Double, Double>? = null
                var unsized = 0
                for (signal in changed) {
                    // After the frame that shows the change, and at most once per `sampling.mutation`.
                    withFrameNanos { }
                    val since = lastRead.elapsedNow().inWholeMilliseconds
                    delay(if (soon) 1 else (interval - since).coerceAtLeast(1))
                    soon = false
                    lastRead = TimeSource.Monotonic.markNow()
                    val reading = read(host, privacy) ?: continue
                    val size = reading.root.width to reading.root.height
                    if (size.first <= 0.0 || size.second <= 0.0) {
                        // The screen has no size yet: Compose has not laid it out. There is nothing to
                        // record, and it is read again with each frame, for a while, in case nothing else changes.
                        if (unsized++ < UNSIZED_READINGS) {
                            soon = true
                            changed.trySend(Unit)
                        }
                        continue
                    }
                    unsized = 0
                    // A window that is opening or being resized changes its size many times a second,
                    // and every new size is a full snapshot. A reading is handed over once the size
                    // has been the same for two readings in a row.
                    if (SIZE_STARTS_A_SNAPSHOT && size != settled) {
                        soon = settled == null
                        settled = size
                        changed.trySend(Unit)
                        continue
                    }
                    host.onReading(reading)
                }
            } finally {
                pointers()
                observer.dispose()
                asked.cancel()
            }
        }

    private fun read(
        host: ReaderHost,
        privacy: Privacy,
    ): Reading? {
        val anchor = anchor ?: return null
        return try {
            val internals =
                full ?: try {
                    ComposeInternals.check(anchor)
                    true
                } catch (_: Throwable) {
                    // A Compose release in which a declaration this reader uses is gone or changed.
                    false
                }.also { full = it }
            val main: LayoutInfo? = if (internals) ComposeInternals.top(anchor) else null
            val tree = if (internals) FullTree else LimitedTree(roots.tables.toList())
            reader.longestDrawing(host.options.maxDrawingLength)
            reader.read(main, anchor.requireDensity().density, tree, privacy, windowTitle())
        } catch (error: Throwable) {
            host.onReaderError(error)
            null
        }
    }

    private companion object {
        /** How many readings in a row may find a screen with no size before the reader waits for a change. */
        const val UNSIZED_READINGS = 60
    }
}

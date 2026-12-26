package io.rrmobile.kmp

import io.rrmobile.kmp.internal.ActiveRecording
import io.rrmobile.kmp.internal.PlatformInfo
import io.rrmobile.kmp.internal.RecorderBridge
import io.rrmobile.kmp.internal.RecordingSession
import io.rrmobile.kmp.internal.checkedOptions
import kotlinx.coroutines.channels.Channel
import kotlinx.coroutines.channels.awaitClose
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.buffer
import kotlinx.coroutines.flow.callbackFlow
import java.awt.EventQueue
import java.util.Locale

/**
 * The recorder on the desktop. There is no native SDK here: this SDK reads the Compose screens,
 * makes the events and calls `emit` (specs/platforms/kmp.md, "Desktop").
 */
@OptIn(RRMobileInternalApi::class)
public actual object RRMobile {
    /**
     * Starts a recording of the app's first window. Call it on the event dispatch thread of AWT.
     * The app's content has to be inside the root composable of the artifact `record-compose`.
     * [desktop] holds what only the desktop has.
     */
    public fun record(
        options: RecordOptions = RecordOptions(),
        desktop: DesktopOptions = DesktopOptions(),
        emit: (event: Event, isCheckout: Boolean) -> Unit,
    ): StopHandle {
        if (!EventQueue.isDispatchThread()) {
            report(options, IllegalStateException("RRMobile.record must be called on the event dispatch thread. Nothing was started."))
            return StopHandle {}
        }
        val session = RecordingSession(checkedOptions(options), emit, platformInfo())
        if (!ActiveRecording.begin(session)) {
            report(options, IllegalStateException("A recording is active already. Nothing was started."))
            return StopHandle {}
        }
        session.start()
        RecorderBridge.setHost(session)
        // In the background the app is not read (specs/platforms/kmp.md, "Lifecycle and keyboard").
        val lifecycle =
            DesktopLifecycle(desktop.background) { background ->
                if (session.isStopped) return@DesktopLifecycle
                if (background) {
                    session.background()
                    if (RecorderBridge.host.value === session) RecorderBridge.setHost(null)
                } else {
                    session.foreground()
                    if (RecorderBridge.host.value == null && ActiveRecording.current === session) RecorderBridge.setHost(session)
                }
            }
        lifecycle.start()
        return StopHandle {
            lifecycle.stop()
            if (RecorderBridge.host.value === session) RecorderBridge.setHost(null)
            ActiveRecording.end(session)
            session.stop()
        }
    }

    /**
     * The events as a cold flow: collecting it starts the recording, and cancelling the
     * collector stops it. No event is dropped because the collector is slow.
     */
    public fun recordAsFlow(
        options: RecordOptions = RecordOptions(),
        desktop: DesktopOptions = DesktopOptions(),
    ): Flow<RecordedEvent> =
        callbackFlow {
            if (ActiveRecording.current != null) {
                close(IllegalStateException("A recording is active already."))
                return@callbackFlow
            }
            val stop = record(options, desktop) { event, isCheckout -> trySend(RecordedEvent(event, isCheckout)) }
            awaitClose { stop() }
        }.buffer(Channel.UNLIMITED)

    public actual fun takeFullSnapshot(isCheckout: Boolean) {
        val session = ActiveRecording.current ?: return
        // A new reading first, so that the snapshot holds the screen as it is now.
        RecorderBridge.requestReading()
        session.takeFullSnapshot(isCheckout)
    }

    public actual fun setScreenName(name: String) {
        ActiveRecording.current?.setScreenName(name)
    }

    public actual fun addCustomEvent(
        tag: String,
        payload: Any?,
    ) {
        ActiveRecording.current?.addCustomEvent(tag, payload)
    }

    public actual fun addAnnotation(annotation: Annotation) {
        ActiveRecording.current?.addAnnotation(annotation)
    }

    private fun platformInfo(): PlatformInfo {
        val name = System.getProperty("os.name").orEmpty().lowercase()
        val os =
            when {
                name.contains("mac") || name.contains("darwin") -> "macos"
                name.contains("win") -> "windows"
                else -> "linux"
            }
        return PlatformInfo(
            os = os,
            osVersion = System.getProperty("os.version").orEmpty(),
            locale = Locale.getDefault().toLanguageTag(),
            // The version of a packaged app, where the JVM says it.
            appVersion = System.getProperty("jpackage.app-version").orEmpty(),
            appBuild = "",
        )
    }

    private fun report(
        options: RecordOptions,
        error: Throwable,
    ) {
        try {
            options.errorHandler?.invoke(error)
        } catch (_: Throwable) {
        }
    }
}

package io.rrmobile.demo.kmp.catalog.theme

import androidx.compose.runtime.Composable
import io.rrmobile.demo.kmp.catalog.components.TargetNotice

@Composable
internal actual fun RotationControls() {
    Readout(text = "A desktop window does not turn: resize it, and the lines above follow", tag = "THM-05-rotation")
}

@Composable
internal actual fun sharedScreenText(): String = "yes, every desktop window is a free one"

internal actual fun processId(): Long? = ProcessHandle.current().pid()

@Composable
internal actual fun rememberSendToBackground(): (() -> Unit)? = null

@Composable
internal actual fun AssistiveServices() {
    TargetNotice(what = "The list of running accessibility services", why = "cannot be read from Compose")
}

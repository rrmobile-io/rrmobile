package io.rrmobile.demo.kmp.catalog.theme

import androidx.compose.runtime.Composable
import io.rrmobile.demo.kmp.catalog.components.TargetNotice

@Composable
internal actual fun RotationControls() {
    Readout(
        text = "A page cannot hold the orientation: resize the browser or turn the phone, and the lines above follow",
        tag = "THM-05-rotation",
    )
}

@Composable
internal actual fun sharedScreenText(): String = "no, the page fills its browser tab"

internal actual fun processId(): Long? = null

@Composable
internal actual fun rememberSendToBackground(): (() -> Unit)? = null

@Composable
internal actual fun AssistiveServices() {
    TargetNotice(what = "The list of running accessibility services", why = "is not something a browser tells a page")
}

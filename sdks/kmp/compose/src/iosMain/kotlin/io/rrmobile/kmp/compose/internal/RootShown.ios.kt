package io.rrmobile.kmp.compose.internal

import io.rrmobile.kmp.internal.IosSdk
import kotlin.concurrent.AtomicInt

private val said = AtomicInt(0)

/**
 * Compose screens do not join the iOS SDK's recording yet, and this SDK's reader does not run on
 * iOS. Its markers reach nothing there either, also not a native view inside a Compose screen,
 * which the iOS SDK reads. The log says so once, the first time a root composable is shown
 * (feature spec 014, rule 51).
 */
internal actual fun rootShown() {
    if (said.compareAndSet(0, 1)) {
        IosSdk.log(
            "rrmobile: Compose screens are not recorded on iOS yet, and the markers of this SDK change nothing there. " +
                "A native view inside a Compose screen is recorded by the iOS SDK's own rules: mark the native view itself to hide it.",
        )
    }
}

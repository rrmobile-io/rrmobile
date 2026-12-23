package io.rrmobile.kmp.compose

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

// Not built yet on Android. The Android SDK records there, and this SDK does not call it yet:
// no recording can be started from this SDK on Android, so nothing is read and nothing recorded.
// When it is built, each marker is the Android SDK's modifier of the same name.

@Composable
public actual fun RRMobileRoot(content: @Composable () -> Unit) {
    content()
}

public actual fun Modifier.rrBlock(): Modifier = this

public actual fun Modifier.rrIgnore(): Modifier = this

public actual fun Modifier.rrMask(): Modifier = this

public actual fun Modifier.rrUnmask(): Modifier = this

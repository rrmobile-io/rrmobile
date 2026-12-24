package io.rrmobile.kmp.compose

import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import io.rrmobile.android.compose.rrBlock as nativeBlock
import io.rrmobile.android.compose.rrIgnore as nativeIgnore
import io.rrmobile.android.compose.rrImageUrl as nativeImageUrl
import io.rrmobile.android.compose.rrMask as nativeMask
import io.rrmobile.android.compose.rrUnmask as nativeUnmask

// On Android the Android SDK reads the screen, and this SDK's reader does not run. Each marker
// is the Android SDK's modifier of the same name, so the Android SDK reads it as its own
// (feature spec 014, rules 3 and 4).

/** Does nothing on Android: the Android SDK finds the screen itself. */
@Composable
public actual fun RRMobileRoot(content: @Composable () -> Unit) {
    content()
}

public actual fun Modifier.rrBlock(): Modifier = nativeBlock()

public actual fun Modifier.rrIgnore(): Modifier = nativeIgnore()

public actual fun Modifier.rrMask(): Modifier = nativeMask()

public actual fun Modifier.rrUnmask(): Modifier = nativeUnmask()

public actual fun Modifier.rrImageUrl(url: String?): Modifier = nativeImageUrl(url)

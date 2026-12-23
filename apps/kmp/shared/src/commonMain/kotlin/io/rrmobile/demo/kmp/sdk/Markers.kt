package io.rrmobile.demo.kmp.sdk

import androidx.compose.ui.Modifier
import io.rrmobile.kmp.compose.rrBlock as sdkBlock
import io.rrmobile.kmp.compose.rrImageUrl as sdkImageUrl
import io.rrmobile.kmp.compose.rrMask as sdkMask
import io.rrmobile.kmp.compose.rrUnmask as sdkUnmask

// The SDK's markers, under the names the screens use. They do their work on Android, where they
// are the Android SDK's, and on the desktop and the web, where sdks/kmp reads the screen itself.
// On iOS the SDK does not read Compose screens yet, so they change nothing there, also not around
// a native view, which the iOS SDK records by its own rules.

/** What is inside is recorded with its text masked. */
fun Modifier.rrMask(): Modifier = sdkMask()

/** What is inside is recorded as typed or written, even where the SDK masks by default. */
fun Modifier.rrUnmask(): Modifier = sdkUnmask()

/** What is inside is not recorded: the replay shows an empty box of the same size. */
fun Modifier.rrBlock(): Modifier = sdkBlock()

/**
 * The address an image was loaded from, which Compose does not keep. Recorded on Android; the
 * SDK's own reader does not read it yet on the other targets.
 */
fun Modifier.rrImageUrl(url: String): Modifier = sdkImageUrl(url)

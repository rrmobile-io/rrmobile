package io.rrmobile.demo.kmp.sdk

import androidx.compose.ui.Modifier
import io.rrmobile.kmp.compose.rrBlock as sdkBlock
import io.rrmobile.kmp.compose.rrMask as sdkMask
import io.rrmobile.kmp.compose.rrUnmask as sdkUnmask

// The SDK's privacy markers, under the names the screens use. They do their work on the desktop,
// where sdks/kmp records; on the other targets the SDK does not record yet.

/** What is inside is recorded with its text masked. */
fun Modifier.rrMask(): Modifier = sdkMask()

/** What is inside is recorded as typed or written, even where the SDK masks by default. */
fun Modifier.rrUnmask(): Modifier = sdkUnmask()

/** What is inside is not recorded: the replay shows an empty box of the same size. */
fun Modifier.rrBlock(): Modifier = sdkBlock()

/**
 * The address an image was loaded from, which Compose does not keep. A stand-in: the SDK has no
 * such marker yet, so this changes nothing.
 */
@Suppress("UNUSED_PARAMETER")
fun Modifier.rrImageUrl(url: String): Modifier = this

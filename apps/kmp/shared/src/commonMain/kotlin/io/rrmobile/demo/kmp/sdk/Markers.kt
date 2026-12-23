package io.rrmobile.demo.kmp.sdk

import androidx.compose.ui.Modifier

// Stand-ins for the SDK's privacy markers. sdks/kmp does not exist yet, so these change nothing:
// they keep each marker at the place in the app where the SDK's own modifier of the same name
// will go. When the SDK exists, this file is deleted and the imports point at the SDK.

/** What is inside is recorded with its text masked. */
fun Modifier.rrMask(): Modifier = this

/** What is inside is recorded as typed or written, even where the SDK masks by default. */
fun Modifier.rrUnmask(): Modifier = this

/** What is inside is not recorded: the replay shows an empty box of the same size. */
fun Modifier.rrBlock(): Modifier = this

/** The address an image was loaded from, which Compose does not keep. */
@Suppress("UNUSED_PARAMETER")
fun Modifier.rrImageUrl(url: String): Modifier = this

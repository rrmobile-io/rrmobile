package io.rrmobile.kmp.compose

import androidx.compose.ui.Modifier

// The privacy markers (specs/api/privacy.md, specs/platforms/kmp.md, "Markers"). Each holds for
// the node it is on and everything inside it.

/** Block: nothing of the node is recorded. A placeholder of its size takes its place. */
public expect fun Modifier.rrBlock(): Modifier

/** Ignore: the input is recorded, and no change to its value. */
public expect fun Modifier.rrIgnore(): Modifier

/** Mask: all text and input values in the node are masked. */
public expect fun Modifier.rrMask(): Modifier

/** Unmask: text and input values in the node are recorded as they are. */
public expect fun Modifier.rrUnmask(): Modifier

/**
 * Tells the recorder the address of the network image this node shows, which Compose does not
 * keep (specs/platforms/kmp.md, "Image URLs"). A null [url] does nothing.
 */
public expect fun Modifier.rrImageUrl(url: String?): Modifier

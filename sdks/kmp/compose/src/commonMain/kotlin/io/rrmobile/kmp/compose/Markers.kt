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

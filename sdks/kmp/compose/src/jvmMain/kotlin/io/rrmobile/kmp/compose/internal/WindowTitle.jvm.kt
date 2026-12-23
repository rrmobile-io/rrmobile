package io.rrmobile.kmp.compose.internal

import java.awt.Frame

/** The title of the app's first window that is shown (specs/platforms/kmp.md, "Screen names"). */
internal actual fun windowTitle(): String =
    Frame.getFrames().firstOrNull { it.isShowing }?.title ?: ""

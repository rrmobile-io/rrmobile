package io.rrmobile.demo.kmp.platform

import androidx.compose.ui.Modifier

/**
 * Keeps the system's back gesture off this view, so a drag that starts at the screen's edge
 * reaches it. Only Android has such a gesture to hold off; elsewhere this changes nothing.
 */
expect fun Modifier.systemGestureExclusion(): Modifier

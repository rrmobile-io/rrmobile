package io.rrmobile.demo.kmp.platform

import androidx.compose.foundation.systemGestureExclusion as androidSystemGestureExclusion
import androidx.compose.ui.Modifier

actual fun Modifier.systemGestureExclusion(): Modifier = androidSystemGestureExclusion()

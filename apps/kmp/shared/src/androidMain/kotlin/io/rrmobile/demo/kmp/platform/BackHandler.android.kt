package io.rrmobile.demo.kmp.platform

import androidx.compose.runtime.Composable

/** The activity's own handler, so back behaves as in any Android Compose app. */
@Composable
actual fun BackHandler(enabled: Boolean, onBack: () -> Unit) {
    androidx.activity.compose.BackHandler(enabled = enabled, onBack = onBack)
}

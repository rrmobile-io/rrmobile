package io.rrmobile.demo.kmp.catalog.animation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.MotionDurationScale

@Composable
internal actual fun systemAnimationSetting(): String? {
    // Compose reads the system setting into this value and follows it while the app runs.
    val scale = rememberCoroutineScope().coroutineContext[MotionDurationScale]?.scaleFactor ?: 1f
    return "Animator duration scale now: $scale"
}

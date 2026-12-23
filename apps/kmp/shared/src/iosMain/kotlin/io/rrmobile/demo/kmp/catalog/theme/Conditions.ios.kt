package io.rrmobile.demo.kmp.catalog.theme

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import platform.Foundation.NSNotificationCenter
import platform.Foundation.NSOperationQueue
import platform.Foundation.NSProcessInfo
import platform.UIKit.UIAccessibilityAssistiveTouchStatusDidChangeNotification
import platform.UIKit.UIAccessibilityIsAssistiveTouchRunning
import platform.UIKit.UIAccessibilityIsSwitchControlRunning
import platform.UIKit.UIAccessibilityIsVoiceOverRunning
import platform.UIKit.UIAccessibilitySwitchControlStatusDidChangeNotification
import platform.UIKit.UIAccessibilityVoiceOverStatusDidChangeNotification

@Composable
internal actual fun RotationControls() {
    // An iOS app says which orientations it takes in its Info.plist; this page holds none.
    Readout(
        text = "iOS turns the window when the phone turns. In the simulator: Command and the left or right arrow",
        tag = "THM-05-rotation",
    )
}

@Composable
internal actual fun sharedScreenText(): String = "not read on iOS; on an iPad the window's size above shows it"

internal actual fun processId(): Long? = NSProcessInfo.processInfo.processIdentifier.toLong()

@Composable
internal actual fun rememberSendToBackground(): (() -> Unit)? = null

/** The assistive features iOS lets an app ask about, each with whether it runs now. */
private fun assistiveFeatures(): List<Pair<String, Boolean>> = listOf(
    "VoiceOver" to UIAccessibilityIsVoiceOverRunning(),
    "Switch Control" to UIAccessibilityIsSwitchControlRunning(),
    "AssistiveTouch" to UIAccessibilityIsAssistiveTouchRunning(),
)

@Composable
internal actual fun AssistiveServices() {
    var features by remember { mutableStateOf(assistiveFeatures()) }
    DisposableEffect(Unit) {
        val center = NSNotificationCenter.defaultCenter
        val observers = listOf(
            UIAccessibilityVoiceOverStatusDidChangeNotification,
            UIAccessibilitySwitchControlStatusDidChangeNotification,
            UIAccessibilityAssistiveTouchStatusDidChangeNotification,
        ).map { name ->
            center.addObserverForName(name = name, `object` = null, queue = NSOperationQueue.mainQueue) { _ ->
                features = assistiveFeatures()
            }
        }
        onDispose { observers.forEach { center.removeObserver(it) } }
    }
    val voiceOver = features.first().second
    val running = features.filter { it.second }.map { it.first }
    // The same two tags as on Android: the screen reader first, then what else runs.
    Readout(
        text = "Explore by touch, as VoiceOver does: " + if (voiceOver) "on" else "off",
        tag = "THM-07-touch-exploration",
    )
    Readout(
        text = "Assistive features running: " + if (running.isEmpty()) "none" else running.joinToString(", "),
        tag = "THM-07-services",
    )
}

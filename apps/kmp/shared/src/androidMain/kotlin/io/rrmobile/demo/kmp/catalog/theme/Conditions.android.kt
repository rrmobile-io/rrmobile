package io.rrmobile.demo.kmp.catalog.theme

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.pm.ActivityInfo
import android.os.Process
import android.view.accessibility.AccessibilityManager
import androidx.activity.compose.LocalActivity
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp

private enum class Orientation(val label: String, val request: Int) {
    Phone("Follow the phone", ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED),
    Portrait("Portrait", ActivityInfo.SCREEN_ORIENTATION_PORTRAIT),
    Landscape("Landscape", ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE),
}

@Composable
internal actual fun RotationControls() {
    val activity = LocalActivity.current
    var held by rememberSaveable { mutableStateOf(Orientation.Phone) }
    Row(
        modifier = Modifier.padding(top = 8.dp),
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        Orientation.entries.forEach { choice ->
            val chosen = choice == held
            val onClick = {
                held = choice
                activity?.requestedOrientation = choice.request
            }
            val tag = "THM-05-${choice.name.lowercase()}"
            if (chosen) {
                FilledTonalButton(onClick = onClick, modifier = Modifier.testTag(tag)) { Text(text = choice.label) }
            } else {
                OutlinedButton(onClick = onClick, modifier = Modifier.testTag(tag)) { Text(text = choice.label) }
            }
        }
    }
    DisposableEffect(activity) {
        onDispose {
            // A rotation rebuilds the activity and passes here too; the held orientation stays
            // then. Only leaving the page lets the phone decide again.
            if (activity != null && !activity.isChangingConfigurations) {
                activity.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
            }
        }
    }
}

@Composable
internal actual fun sharedScreenText(): String =
    if (LocalActivity.current?.isInMultiWindowMode == true) "yes" else "no"

internal actual fun processId(): Long? = Process.myPid().toLong()

@Composable
internal actual fun rememberSendToBackground(): (() -> Unit)? {
    val activity = LocalActivity.current
    return { activity?.moveTaskToBack(true) }
}

@Composable
internal actual fun AssistiveServices() {
    val context = LocalContext.current
    val manager = remember { context.getSystemService(AccessibilityManager::class.java) }
    fun running(): Int = manager.getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK).size
    var exploring by remember { mutableStateOf(manager.isTouchExplorationEnabled) }
    var services by remember { mutableIntStateOf(running()) }
    DisposableEffect(manager) {
        val state = AccessibilityManager.AccessibilityStateChangeListener { services = running() }
        val touch = AccessibilityManager.TouchExplorationStateChangeListener { exploring = it }
        manager.addAccessibilityStateChangeListener(state)
        manager.addTouchExplorationStateChangeListener(touch)
        onDispose {
            manager.removeAccessibilityStateChangeListener(state)
            manager.removeTouchExplorationStateChangeListener(touch)
        }
    }
    Readout(
        text = "Explore by touch, as TalkBack does: " + if (exploring) "on" else "off",
        tag = "THM-07-touch-exploration",
    )
    Readout(text = "Accessibility services running: $services", tag = "THM-07-services")
}

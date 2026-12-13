package com.example.rrmobile.compose.catalog.theme

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.os.Process
import android.os.SystemClock
import android.view.accessibility.AccessibilityManager
import androidx.activity.compose.LocalActivity
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.adaptive.currentWindowAdaptiveInfoV2
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.CustomAccessibilityAction
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.customActions
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.window.core.layout.WindowSizeClass
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.Element
import java.util.Locale
import kotlin.math.roundToInt

private enum class Orientation(val label: String, val request: Int) {
    Phone("Follow the phone", ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED),
    Portrait("Portrait", ActivityInfo.SCREEN_ORIENTATION_PORTRAIT),
    Landscape("Landscape", ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE),
}

@Composable
internal fun WindowSize() {
    Element(
        id = "THM-05",
        title = "Rotation and window size",
        note = "What the window is now. Turn the phone, put the app in split screen or open it on a " +
            "foldable, and the lines change mid-session. The buttons hold the orientation of this " +
            "activity until the page is left.",
    ) {
        val activity = LocalActivity.current
        val configuration = LocalConfiguration.current
        val window = LocalWindowInfo.current.containerDpSize
        val info = currentWindowAdaptiveInfoV2()
        val sizeClass = info.windowSizeClass
        val widthClass = when {
            sizeClass.isWidthAtLeastBreakpoint(WindowSizeClass.WIDTH_DP_EXTRA_LARGE_LOWER_BOUND) -> "extra large"
            sizeClass.isWidthAtLeastBreakpoint(WindowSizeClass.WIDTH_DP_LARGE_LOWER_BOUND) -> "large"
            sizeClass.isWidthAtLeastBreakpoint(WindowSizeClass.WIDTH_DP_EXPANDED_LOWER_BOUND) -> "expanded"
            sizeClass.isWidthAtLeastBreakpoint(WindowSizeClass.WIDTH_DP_MEDIUM_LOWER_BOUND) -> "medium"
            else -> "compact"
        }
        val turned = if (configuration.orientation == Configuration.ORIENTATION_LANDSCAPE) "landscape" else "portrait"
        val shared = activity?.isInMultiWindowMode == true
        val posture = info.windowPosture
        val hinge = posture.hingeList.firstOrNull()
        val fold = when {
            posture.isTabletop -> "half open, like a laptop on a table"
            hinge == null -> "none"
            hinge.isFlat -> "flat, " + if (hinge.isVertical) "running top to bottom" else "running side to side"
            else -> "half open"
        }
        Readout(
            text = "Window: ${window.width.value.roundToInt()} x ${window.height.value.roundToInt()} dp, $turned",
            tag = "THM-05-window",
        )
        Readout(text = "Width class: $widthClass", tag = "THM-05-class")
        Readout(text = "Split screen or a free window: " + if (shared) "yes" else "no", tag = "THM-05-multi-window")
        Readout(text = "Fold: $fold", tag = "THM-05-fold")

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
}

/**
 * The activity's lifecycle events, seen while the THM-06 row is on screen. Kept for the process,
 * so a rotation does not clear it; a new process starts it again.
 */
private object LifecycleLog {
    val started: Long = SystemClock.elapsedRealtime()
    val events = mutableStateListOf<String>()

    fun add(event: Lifecycle.Event) {
        val seconds = (SystemClock.elapsedRealtime() - started) / 1000.0
        events.add(0, String.format(Locale.US, "%.1f s  %s", seconds, event.name))
        if (events.size > 10) events.removeAt(events.lastIndex)
    }
}

@Composable
internal fun AppLifecycle() {
    Element(
        id = "THM-06",
        title = "App lifecycle",
        note = "Background, foreground, and a process that ends and comes back. To see the last: leave " +
            "the app, end its process with `adb shell am kill com.example.rrmobile.compose`, then open " +
            "it again from the recent apps. The page comes back with what it saved.",
    ) {
        val activity = LocalActivity.current
        val lifecycle = LocalLifecycleOwner.current.lifecycle
        DisposableEffect(lifecycle) {
            val observer = LifecycleEventObserver { _, event -> LifecycleLog.add(event) }
            lifecycle.addObserver(observer)
            onDispose { lifecycle.removeObserver(observer) }
        }
        val process = Process.myPid()
        val savedProcess = rememberSaveable { process }
        var saved by rememberSaveable { mutableIntStateOf(0) }
        Readout(
            text = if (savedProcess == process) {
                "Process $process, the one that opened this page"
            } else {
                "Process $process: a new one. Process $savedProcess ended, and the page was restored from what it saved"
            },
            tag = "THM-06-process",
        )
        Row(
            modifier = Modifier.padding(top = 8.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            OutlinedButton(onClick = { saved += 1 }, modifier = Modifier.testTag("THM-06-add")) {
                Text(text = "Add one")
            }
            Text(
                text = "Saved count: $saved",
                modifier = Modifier.testTag("THM-06-saved"),
                style = MaterialTheme.typography.bodyMedium,
            )
        }
        FilledTonalButton(
            onClick = { activity?.moveTaskToBack(true) },
            modifier = Modifier
                .padding(top = 8.dp)
                .testTag("THM-06-background"),
        ) {
            Text(text = "Go to the background")
        }
        Caption(text = "Events of this screen, newest first")
        Text(
            text = LifecycleLog.events.joinToString("\n").ifEmpty { "None yet" },
            modifier = Modifier.testTag("THM-06-events"),
            style = MaterialTheme.typography.bodySmall,
        )
    }
}

@Composable
internal fun AccessibilityServices() {
    Element(
        id = "THM-07",
        title = "Accessibility services",
        note = "TalkBack is turned on in the phone's settings, or with both volume keys held if the " +
            "shortcut is set up. The lines follow it as it changes. Below are elements that mean " +
            "something to a screen reader.",
    ) {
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

        Caption(text = "A heading")
        Text(
            text = "Order summary",
            modifier = Modifier.semantics { heading() },
            style = MaterialTheme.typography.titleMedium,
        )
        Caption(text = "An icon and a text read as one")
        Row(
            modifier = Modifier.semantics(mergeDescendants = true) {},
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Icon(painter = painterResource(R.drawable.ic_star), contentDescription = "Rated")
            Text(text = "4.5 out of 5", modifier = Modifier.padding(start = 8.dp))
        }
        Caption(text = "A count read out when it changes")
        var count by rememberSaveable { mutableIntStateOf(0) }
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            OutlinedButton(onClick = { count += 1 }, modifier = Modifier.testTag("THM-07-add")) { Text(text = "Add one") }
            Text(
                text = "Count: $count",
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            )
        }
        Caption(text = "A row with an action of its own")
        var read by rememberSaveable { mutableStateOf(false) }
        Text(
            text = "A message, " + if (read) "read" else "not read yet",
            modifier = Modifier
                .semantics {
                    customActions = listOf(
                        CustomAccessibilityAction(if (read) "Mark as not read" else "Mark as read") {
                            read = !read
                            true
                        },
                    )
                }
                .testTag("THM-07-message"),
            style = MaterialTheme.typography.bodyLarge,
        )
    }
}

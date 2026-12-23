package io.rrmobile.demo.kmp.catalog.theme

import io.rrmobile.demo.kmp.resources.*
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
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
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
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.platform.fixed
import io.rrmobile.demo.kmp.platform.uptimeMillis
import kotlin.math.roundToInt

/*
 * What each target gives of the conditions below. The rows are shared; these are the parts only
 * the system can answer, each written once per target in Conditions.<target>.kt.
 */

/**
 * THM-05: the buttons that hold the screen's orientation, where an app can hold it (Android), or
 * a line that says how the window turns on this target.
 */
@Composable
internal expect fun RotationControls()

/** THM-05: whether the window shares the screen with other apps, in words. */
@Composable
internal expect fun sharedScreenText(): String

/** THM-06: the number of the process the app runs in, or null where the target gives none. */
internal expect fun processId(): Long?

/** THM-06: sends the app to the background, or null where an app cannot do that to itself. */
@Composable
internal expect fun rememberSendToBackground(): (() -> Unit)?

/** THM-07: the lines that say which assistive services run, or a notice where that cannot be read. */
@Composable
internal expect fun AssistiveServices()

@Composable
internal fun WindowSize() {
    Element(
        id = "THM-05",
        title = "Rotation and window size",
        note = when (currentTarget) {
            Target.Android -> "What the window is now. Turn the phone, put the app in split screen or open it on a " +
                "foldable, and the lines change mid-session. The buttons hold the orientation of this " +
                "activity until the page is left."
            Target.Ios -> "What the window is now. Turn the phone, or put the app in Split View on an iPad, and " +
                "the lines change mid-session."
            Target.Desktop, Target.Web -> "What the window is now. Resize it, and the lines change mid-session."
        },
    ) {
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
        // Wider than tall is landscape, on every target: Android's own answer follows the same rule.
        val turned = if (window.width > window.height) "landscape" else "portrait"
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
        Readout(text = "Split screen or a free window: " + sharedScreenText(), tag = "THM-05-multi-window")
        Readout(text = "Fold: $fold", tag = "THM-05-fold")
        RotationControls()
    }
}

/**
 * The app's lifecycle events, seen while the THM-06 row is on screen. Kept for the process,
 * so a rotation does not clear it; a new process starts it again.
 */
private object LifecycleLog {
    val started: Long = uptimeMillis()
    val events = mutableStateListOf<String>()

    fun add(event: Lifecycle.Event) {
        val seconds = (uptimeMillis() - started) / 1000.0
        events.add(0, "${seconds.fixed(1)} s  ${event.name}")
        if (events.size > 10) events.removeAt(events.lastIndex)
    }
}

@Composable
internal fun AppLifecycle() {
    Element(
        id = "THM-06",
        title = "App lifecycle",
        note = when (currentTarget) {
            Target.Android -> "Background, foreground, and a process that ends and comes back. To see the last: leave " +
                "the app, end its process with `adb shell am kill io.rrmobile.demo.kmp`, then open " +
                "it again from the recent apps. The page comes back with what it saved."
            Target.Ios -> "Background and foreground. Go to the home screen and come back, and the events " +
                "below show it. A process that iOS ends starts the app from its first screen."
            Target.Desktop -> "Background and foreground. Click another window or minimize this one, then " +
                "come back, and the events below show it."
            Target.Web -> "Background and foreground. Go to another tab and come back, and the events " +
                "below show it. A reload starts the app from its first screen."
        },
    ) {
        val lifecycle = LocalLifecycleOwner.current.lifecycle
        DisposableEffect(lifecycle) {
            val observer = LifecycleEventObserver { _, event -> LifecycleLog.add(event) }
            lifecycle.addObserver(observer)
            onDispose { lifecycle.removeObserver(observer) }
        }
        val process = processId()
        val savedProcess = rememberSaveable { process ?: -1L }
        var saved by rememberSaveable { mutableIntStateOf(0) }
        Readout(
            text = when {
                process == null -> "No process number on ${currentTarget.label}: the page runs inside the browser"
                savedProcess == process -> "Process $process, the one that opened this page"
                else -> "Process $process: a new one. Process $savedProcess ended, and the page was restored from what it saved"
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
        val sendToBackground = rememberSendToBackground()
        if (sendToBackground != null) {
            FilledTonalButton(
                onClick = sendToBackground,
                modifier = Modifier
                    .padding(top = 8.dp)
                    .testTag("THM-06-background"),
            ) {
                Text(text = "Go to the background")
            }
        } else {
            Caption(text = "An app cannot send itself to the background on ${currentTarget.label}: leave it by hand")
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
        note = when (currentTarget) {
            Target.Ios -> "VoiceOver is turned on in the phone's settings, or with three presses of the side " +
                "button if the shortcut is set up. The lines follow it as it changes. Below are elements " +
                "that mean something to a screen reader."
            Target.Desktop, Target.Web -> "A screen reader is turned on in the system's settings. Below are " +
                "elements that mean something to it."
            Target.Android -> "TalkBack is turned on in the phone's settings, or with both volume keys held if the " +
                "shortcut is set up. The lines follow it as it changes. Below are elements that mean " +
                "something to a screen reader."
        },
    ) {
        AssistiveServices()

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
            Icon(painter = painterResource(Res.drawable.ic_star), contentDescription = "Rated")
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

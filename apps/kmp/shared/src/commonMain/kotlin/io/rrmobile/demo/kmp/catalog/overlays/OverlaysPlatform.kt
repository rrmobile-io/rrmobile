package io.rrmobile.demo.kmp.catalog.overlays

import androidx.compose.runtime.Composable

// The parts of the overlays section that are not the same on every target. Each has a file
// beside this one for every target: OverlaysPlatform.android.kt and so on.

/**
 * OVL-14: a button for each overlay of the system that this target has. A toast, the camera
 * permission dialog and the share sheet on Android; an alert and the share sheet on iOS; a file
 * dialog on desktop; the browser's alert on the web. The buttons go into the row's FlowRow.
 *
 * @param onResult gets a line that says what happened, for the row's result line
 */
@Composable
internal expect fun SystemOverlayButtons(onResult: (String) -> Unit)

/**
 * OVL-K01: an area with a menu for the right mouse button. Only desktop has it; the row shows a
 * notice on the other targets.
 *
 * @param onResult gets the label of the menu item that was picked
 */
@Composable
internal expect fun ContextMenuAreaDemo(onResult: (String) -> Unit)

/** OVL-K02: areas that show a tooltip while the pointer rests on them. Only desktop has it. */
@Composable
internal expect fun TooltipAreaDemo()

package io.rrmobile.demo.kmp.catalog.overlays

import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.uikit.LocalUIViewController
import kotlinx.cinterop.ExperimentalForeignApi
import kotlinx.cinterop.useContents
import platform.CoreGraphics.CGRectMake
import platform.UIKit.UIActivityViewController
import platform.UIKit.UIAlertAction
import platform.UIKit.UIAlertActionStyleCancel
import platform.UIKit.UIAlertActionStyleDefault
import platform.UIKit.UIAlertController
import platform.UIKit.UIAlertControllerStyleAlert
import platform.UIKit.UIViewController
import platform.UIKit.popoverPresentationController

/** The controller on top: the app's own, or a screen that one already shows over it. */
private fun UIViewController.topMost(): UIViewController {
    var top = this
    while (true) top = top.presentedViewController ?: return top
}

@OptIn(ExperimentalForeignApi::class)
@Composable
internal actual fun SystemOverlayButtons(onResult: (String) -> Unit) {
    // UIKit shows its own overlays from a view controller. This is the one the Compose app is in.
    val controller = LocalUIViewController.current

    OutlinedButton(
        onClick = {
            val alert = UIAlertController.alertControllerWithTitle(
                title = "An alert from the system",
                message = "UIKit draws this one, not Compose.",
                preferredStyle = UIAlertControllerStyleAlert,
            )
            alert.addAction(
                UIAlertAction.actionWithTitle(title = "Cancel", style = UIAlertActionStyleCancel) {
                    onResult("The alert was closed with Cancel")
                },
            )
            alert.addAction(
                UIAlertAction.actionWithTitle(title = "OK", style = UIAlertActionStyleDefault) {
                    onResult("The alert was closed with OK")
                },
            )
            controller.topMost().presentViewController(alert, animated = true, completion = null)
            onResult("An alert was asked for")
        },
        modifier = Modifier.testTag("OVL-14-alert"),
    ) {
        Text(text = "Show an alert")
    }
    OutlinedButton(
        onClick = {
            val share = UIActivityViewController(
                activityItems = listOf("Linen Button Midi, from the demo shop"),
                applicationActivities = null,
            )
            val from = controller.topMost()
            // An iPad shows the sheet as a popover, which must be told where it comes from.
            share.popoverPresentationController?.let { popover ->
                popover.sourceView = from.view
                popover.sourceRect = from.view.bounds.useContents {
                    CGRectMake(size.width / 2, size.height / 2, 0.0, 0.0)
                }
            }
            from.presentViewController(share, animated = true, completion = null)
            onResult("The share sheet was asked for")
        },
        modifier = Modifier.testTag("OVL-14-share"),
    ) {
        Text(text = "Open the share sheet")
    }
}

@Composable
internal actual fun ContextMenuAreaDemo(onResult: (String) -> Unit) {
}

@Composable
internal actual fun TooltipAreaDemo() {
}

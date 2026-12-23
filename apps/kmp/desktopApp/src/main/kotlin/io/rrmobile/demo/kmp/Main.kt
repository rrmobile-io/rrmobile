package io.rrmobile.demo.kmp

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.painter.Painter
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.DialogWindow
import androidx.compose.ui.window.MenuBar
import androidx.compose.ui.window.Tray
import androidx.compose.ui.window.Window
import androidx.compose.ui.window.application
import androidx.compose.ui.window.rememberDialogState
import androidx.compose.ui.window.rememberWindowState
import io.rrmobile.demo.kmp.navigation.TestLink
import io.rrmobile.demo.kmp.platform.DesktopShell
import io.rrmobile.demo.kmp.platform.NativeScreen
import io.rrmobile.demo.kmp.sdk.Recording

/**
 * The desktop entry point, and the one place on desktop where the SDK's `record()` is called,
 * through [DesktopRecorder].
 *
 * A check can name a screen as the first argument, such as `catalog/TXT`.
 */
fun main(args: Array<String>) = application {
    val link = remember { TestLink.parse(args.firstOrNull()) }
    // The recording starts with the app, on the thread that runs Compose, and ends with it.
    DisposableEffect(Unit) {
        Recording.recorder = DesktopRecorder()
        Recording.start()
        onDispose { Recording.stop() }
    }

    // Catalog row NAV-21: on desktop the screen in front of the app is a window of its own.
    var nativeWindow by remember { mutableStateOf<((String?) -> Unit)?>(null) }
    // Catalog row NAV-K04: a second Window and a DialogWindow, opened from the row or the menus.
    var secondWindow by remember { mutableStateOf(false) }
    var dialogWindow by remember { mutableStateOf(false) }
    DisposableEffect(Unit) {
        NativeScreen.open = { onClosed -> nativeWindow = onClosed }
        DesktopShell.openSecondWindow = { secondWindow = true }
        DesktopShell.openDialogWindow = { dialogWindow = true }
        onDispose {
            NativeScreen.open = null
            DesktopShell.openSecondWindow = null
            DesktopShell.openDialogWindow = null
        }
    }

    Tray(
        icon = TrayIcon,
        tooltip = "rrmobile kmp",
        menu = {
            Item("Open a Window", onClick = { secondWindow = true })
            Separator()
            Item("Quit", onClick = ::exitApplication)
        },
    )

    Window(
        onCloseRequest = ::exitApplication,
        title = "rrmobile kmp",
        // A phone's shape to start with, so the screens look as they do on a phone.
        state = rememberWindowState(width = 440.dp, height = 900.dp),
    ) {
        MenuBar {
            Menu("Windows") {
                Item("Open a Window", onClick = { secondWindow = true })
                Item("Open a DialogWindow", onClick = { dialogWindow = true })
            }
        }
        RrmobileApp(openShop = link.openShop, openRoute = link.openRoute)

        if (dialogWindow) {
            DialogWindow(
                onCloseRequest = { dialogWindow = false },
                state = rememberDialogState(width = 380.dp, height = 260.dp),
                title = "A DialogWindow",
            ) {
                AppFrame {
                    SmallWindow(
                        tag = "NAV-K04-dialog",
                        title = "This is a DialogWindow",
                        text = "A window of the system that belongs to the app's window. " +
                            "The app's window cannot be used until this one closes.",
                        closeTag = "NAV-K04-dialog-close",
                        onClose = { dialogWindow = false },
                    )
                }
            }
        }
    }

    if (secondWindow) {
        Window(
            onCloseRequest = { secondWindow = false },
            title = "A second Window",
            state = rememberWindowState(width = 400.dp, height = 300.dp),
        ) {
            AppFrame {
                SmallWindow(
                    tag = "NAV-K04-window",
                    title = "This is a second Window",
                    text = "A window of its own, beside the app's window. Both can be used at the same time.",
                    closeTag = "NAV-K04-window-close",
                    onClose = { secondWindow = false },
                )
            }
        }
    }

    nativeWindow?.let { onClosed ->
        fun close(how: String) {
            nativeWindow = null
            onClosed(how)
        }
        Window(
            onCloseRequest = { close("closed with the window's own button") },
            title = "A window in front of the app",
            state = rememberWindowState(width = 400.dp, height = 320.dp),
        ) {
            AppFrame {
                SmallWindow(
                    tag = "NAV-21-screen",
                    title = "This is another window",
                    text = "A separate window of the system, started from catalog row NAV-21. " +
                        "It follows the theme, the direction and the font scale chosen in the settings.",
                    closeTag = "NAV-21-close",
                    onClose = { close("closed with its button") },
                )
            }
        }
    }
}

@Composable
private fun SmallWindow(tag: String, title: String, text: String, closeTag: String, onClose: () -> Unit) {
    Surface(modifier = Modifier.fillMaxSize().testTag(tag), color = MaterialTheme.colorScheme.background) {
        Column(modifier = Modifier.padding(24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text(text = title, style = MaterialTheme.typography.headlineSmall)
            Text(text = text, style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
            Button(onClick = onClose, modifier = Modifier.testTag(closeTag)) { Text(text = "Close") }
        }
    }
}

/** The Tray icon: one round dot in the app's color. */
private object TrayIcon : Painter() {
    override val intrinsicSize = Size(64f, 64f)

    override fun DrawScope.onDraw() {
        drawCircle(Color(0xFF6750A4))
    }
}

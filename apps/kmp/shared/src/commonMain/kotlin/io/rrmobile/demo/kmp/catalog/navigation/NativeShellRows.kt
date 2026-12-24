package io.rrmobile.demo.kmp.catalog.navigation

import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.OpenDemoButton
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.platform.ShellScreens
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.platform.openShellScreen

/**
 * NAV-K01 to NAV-K03: Compose and the target's own toolkit in one app. Only the iOS shell has
 * these, because only there is the app's root written in another toolkit, SwiftUI. On Android the
 * native screen of NAV-21 covers the same ground with an activity.
 */
@Composable
internal fun ColumnScope.NativeShellRows() {
    val ios = currentTarget == Target.Ios

    Element(
        id = "NAV-K01",
        title = "Compose inside a SwiftUI screen",
        note = "The iOS app starts in SwiftUI. Its root view shows this whole Compose app through one view controller.",
    ) {
        if (ios) {
            Text(
                text = "You are looking at it: everything on this screen is Compose, and the window around it is SwiftUI.",
                style = MaterialTheme.typography.bodyMedium,
            )
        } else {
            TargetNotice(what = "A SwiftUI root", why = "exists in the iOS shell only")
        }
    }

    HorizontalDivider()

    Element(
        id = "NAV-K02",
        title = "A small Compose view between SwiftUI views",
        note = "A SwiftUI screen of the shell, with a Compose card in the middle of its own views.",
    ) {
        if (ios) {
            OpenDemoButton(text = "Open the SwiftUI screen", tag = "NAV-K02-open", onClick = { openShellScreen(ShellScreens.ComposeCard) })
        } else {
            TargetNotice(what = "A SwiftUI screen", why = "exists in the iOS shell only")
        }
    }

    HorizontalDivider()

    Element(
        id = "NAV-K03",
        title = "A SwiftUI screen on shared code",
        note = "The shop's bag, drawn in SwiftUI from the shared shop data: shared logic with native UI.",
    ) {
        if (ios) {
            OpenDemoButton(text = "Open the SwiftUI bag", tag = "NAV-K03-open", onClick = { openShellScreen(ShellScreens.Bag) })
        } else {
            TargetNotice(what = "A SwiftUI screen", why = "exists in the iOS shell only")
        }
    }
}

package io.rrmobile.demo.kmp

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.ComposeUIViewController
import io.rrmobile.demo.kmp.navigation.TestLink
import io.rrmobile.demo.kmp.sdk.DemoMode
import io.rrmobile.kmp.compose.RRMobileRoot
import platform.UIKit.UIViewController

/**
 * The whole Compose app as a view controller, for the iOS shell to show inside its SwiftUI root
 * (catalog row NAV-K01). [link] names a screen to open at once, such as `catalog/TXT`. In the
 * website's demo it opens the shop (sdk/DemoMode.kt).
 */
fun MainViewController(link: String?): UIViewController {
    val test = if (DemoMode.active) TestLink(openShop = true) else TestLink.parse(link)
    return ComposeUIViewController { RrmobileApp(openShop = test.openShop, openRoute = test.openRoute) }
}

/**
 * A small piece of Compose for a SwiftUI screen to place between its own views (catalog row
 * NAV-K02): a card with a counter, under the app's theme and settings. It has a root composable
 * of its own, as every Compose view that is to be recorded has.
 */
fun ComposeCardViewController(): UIViewController = ComposeUIViewController {
    AppFrame {
        // A second Compose view of the app's: it is read, and recorded, as a guest of its own.
        RRMobileRoot {
            var count by rememberSaveable { mutableIntStateOf(0) }
            Card(modifier = Modifier.fillMaxWidth().testTag("NAV-K02-compose")) {
                Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(text = "This card is Compose", style = MaterialTheme.typography.titleMedium)
                    Text(
                        text = "Drawn by the shared Kotlin code, inside a SwiftUI screen. Taps: $count.",
                        modifier = Modifier.testTag("NAV-K02-count"),
                        style = MaterialTheme.typography.bodyMedium,
                    )
                    Button(onClick = { count++ }, modifier = Modifier.testTag("NAV-K02-tap")) { Text(text = "Tap") }
                }
            }
        }
    }
}

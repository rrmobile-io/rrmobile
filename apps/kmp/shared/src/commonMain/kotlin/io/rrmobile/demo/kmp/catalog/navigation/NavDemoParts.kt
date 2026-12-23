package io.rrmobile.demo.kmp.catalog.navigation

import org.jetbrains.compose.resources.DrawableResource
import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.ui.components.AppTopBar

/**
 * The parts the two small apps of NAV-19 share, so the Navigation Compose one and the Navigation 3
 * one look the same and only the library under them differs.
 */

/** The link both apps open. No app outside this one can send it: the manifest declares no filter for it. */
internal const val DemoDeepLink = "rrmobile://demo/orders/7"

/** The three tabs. Each has a back stack of its own. */
internal enum class DemoTab(val label: String, val icon: DrawableResource) {
    Home(label = "Home", icon = Res.drawable.ic_home),
    Search(label = "Search", icon = Res.drawable.ic_search),
    Profile(label = "Profile", icon = Res.drawable.ic_person),
}

/** One move a page offers. The tag ends the button's test tag: "NAV-19-push". */
internal class PageAction(val label: String, val tag: String, val onClick: () -> Unit)

/** One page: its name, what it was opened with, and a button for each move it offers. */
@Composable
internal fun DemoPage(name: String, detail: String, tone: Int, actions: List<PageAction>) {
    val scheme = MaterialTheme.colorScheme
    val color = when (tone % 3) {
        0 -> scheme.surface
        1 -> scheme.surfaceContainerHigh
        else -> scheme.secondaryContainer
    }
    Surface(color = color, modifier = Modifier.fillMaxSize().testTag("NAV-19-page")) {
        Column(
            modifier = Modifier.verticalScroll(rememberScrollState()).padding(24.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            Text(text = name, style = MaterialTheme.typography.headlineSmall, modifier = Modifier.testTag("NAV-19-page-name"))
            Text(
                text = detail,
                style = MaterialTheme.typography.bodyMedium,
                color = scheme.onSurfaceVariant,
                modifier = Modifier.padding(bottom = 8.dp),
            )
            actions.forEach { action ->
                // Outlined, so the buttons stand out on each of the three page colors.
                OutlinedButton(
                    onClick = action.onClick,
                    modifier = Modifier.fillMaxWidth().testTag("NAV-19-${action.tag}"),
                ) {
                    Text(text = action.label)
                }
            }
        }
    }
}

/**
 * The frame of both apps: the top bar, the page, a strip that reports what the library says about
 * the current screen, and the tab bar.
 *
 * @param screen the name the library gives the current screen
 * @param under what the strip says about the rest of the back stack
 * @param changes every screen change since the demo opened, oldest first
 */
@Composable
internal fun NavDemoShell(
    title: String,
    tab: DemoTab,
    onTab: (DemoTab) -> Unit,
    screen: String,
    under: String,
    changes: List<String>,
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
    content: @Composable () -> Unit,
) {
    Scaffold(
        topBar = { AppTopBar(title = title, onOpenSettings = onOpenSettings, onBack = onBack) },
        bottomBar = {
            Column {
                Surface(color = MaterialTheme.colorScheme.inverseSurface, modifier = Modifier.fillMaxWidth()) {
                    Column(modifier = Modifier.padding(horizontal = 16.dp, vertical = 8.dp)) {
                        Text(
                            text = "Screen: $screen",
                            style = MaterialTheme.typography.labelLarge,
                            modifier = Modifier.testTag("NAV-19-screen"),
                        )
                        Text(
                            text = under,
                            style = MaterialTheme.typography.labelMedium,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.testTag("NAV-19-under"),
                        )
                        Text(
                            text = "Screen changes: ${changes.size}. Latest: ${changes.takeLast(3).joinToString(" → ")}",
                            style = MaterialTheme.typography.labelMedium,
                            maxLines = 2,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.testTag("NAV-19-changes"),
                        )
                    }
                }
                NavigationBar {
                    DemoTab.entries.forEach { entry ->
                        NavigationBarItem(
                            selected = entry == tab,
                            onClick = { onTab(entry) },
                            icon = { Icon(painter = painterResource(entry.icon), contentDescription = null) },
                            label = { Text(text = entry.label) },
                            modifier = Modifier.testTag("NAV-19-tab-${entry.label.lowercase()}"),
                        )
                    }
                }
            }
        },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Box(modifier = Modifier.fillMaxSize().padding(padding).consumeWindowInsets(padding)) {
            content()
        }
    }
}

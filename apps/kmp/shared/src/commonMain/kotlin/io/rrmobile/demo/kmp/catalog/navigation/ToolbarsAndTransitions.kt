package io.rrmobile.demo.kmp.catalog.navigation

import androidx.savedstate.read
import io.rrmobile.demo.kmp.resources.*
import androidx.compose.animation.AnimatedContentTransitionScope.SlideDirection
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.FilledIconButton
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FloatingToolbarDefaults
import androidx.compose.material3.FloatingToolbarDefaults.floatingToolbarVerticalNestedScroll
import androidx.compose.material3.HorizontalFloatingToolbar
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.VerticalFloatingToolbar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import androidx.navigation3.runtime.NavEntry
import androidx.navigation3.ui.NavDisplay
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.ChoiceChips
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.DemoList
import io.rrmobile.demo.kmp.catalog.components.Element

@Composable
internal fun FloatingToolbars() {
    Element(
        id = "NAV-16",
        title = "HorizontalFloatingToolbar, VerticalFloatingToolbar",
        note = "A toolbar that floats over the content.",
    ) {
        Caption(text = "HorizontalFloatingToolbar with a floating button. Scroll the list down and it folds into the button; scroll up or tap the button and it opens")
        var expanded by rememberSaveable { mutableStateOf(true) }
        DemoFrame(height = 300.dp) {
            DemoList(
                modifier = Modifier
                    .fillMaxSize()
                    .floatingToolbarVerticalNestedScroll(
                        expanded = expanded,
                        onExpand = { expanded = true },
                        onCollapse = { expanded = false },
                    )
                    .testTag("NAV-16-list"),
                contentPadding = PaddingValues(bottom = 88.dp),
            )
            HorizontalFloatingToolbar(
                expanded = expanded,
                floatingActionButton = {
                    FloatingToolbarDefaults.VibrantFloatingActionButton(
                        onClick = { expanded = !expanded },
                        modifier = Modifier.testTag("NAV-16-fab"),
                    ) {
                        Icon(painter = painterResource(Res.drawable.ic_add), contentDescription = "Add, and open or fold the toolbar")
                    }
                },
                modifier = Modifier.align(Alignment.BottomEnd).padding(16.dp).testTag("NAV-16-horizontal"),
                colors = FloatingToolbarDefaults.vibrantFloatingToolbarColors(),
            ) {
                ToolbarActions()
            }
        }

        Caption(text = "VerticalFloatingToolbar. Expanded, it also shows what comes before and after its main button")
        var verticalExpanded by rememberSaveable { mutableStateOf(false) }
        DemoFrame(height = 280.dp) {
            FilterChip(
                selected = verticalExpanded,
                onClick = { verticalExpanded = !verticalExpanded },
                label = { Text(text = "Expanded") },
                modifier = Modifier.padding(16.dp).testTag("NAV-16-vertical-expanded"),
            )
            VerticalFloatingToolbar(
                expanded = verticalExpanded,
                modifier = Modifier.align(Alignment.CenterEnd).padding(end = 16.dp).testTag("NAV-16-vertical"),
                leadingContent = {
                    IconButton(onClick = {}) {
                        Icon(painter = painterResource(Res.drawable.ic_edit), contentDescription = "Edit")
                    }
                    IconButton(onClick = {}) {
                        Icon(painter = painterResource(Res.drawable.ic_share), contentDescription = "Share")
                    }
                },
                trailingContent = {
                    IconButton(onClick = {}) {
                        Icon(painter = painterResource(Res.drawable.ic_delete), contentDescription = "Delete")
                    }
                },
            ) {
                FilledIconButton(onClick = { verticalExpanded = !verticalExpanded }) {
                    Icon(painter = painterResource(Res.drawable.ic_add), contentDescription = "Add")
                }
            }
        }
    }
}

@Composable
private fun ToolbarActions() {
    listOf(
        "Edit" to Res.drawable.ic_edit,
        "Share" to Res.drawable.ic_share,
        "Delete" to Res.drawable.ic_delete,
    ).forEach { (label, icon) ->
        IconButton(onClick = {}) {
            Icon(painter = painterResource(icon), contentDescription = label)
        }
    }
}

private const val TransitionMillis = 350

@Composable
internal fun Transitions() {
    Element(
        id = "NAV-20",
        title = "Navigation transitions",
        note = "Open a few pages, then go back with the Back button or with the system's back gesture. " +
            "On Android 14 and later a slow drag in from the screen edge moves the page with the finger " +
            "before it lets go: predictive back.",
    ) {
        var library by rememberSaveable { mutableIntStateOf(0) }
        var transition by rememberSaveable { mutableIntStateOf(0) }

        Caption(text = "Library")
        ChoiceChips(
            options = listOf("Navigation Compose", "Navigation 3"),
            selected = library,
            onSelect = { library = it },
            tag = "NAV-20-library",
        )
        Caption(text = "Transition")
        ChoiceChips(
            options = listOf("Slide", "Fade"),
            selected = transition,
            onSelect = { transition = it },
            tag = "NAV-20-transition",
        )
        DemoFrame(height = 240.dp, modifier = Modifier.padding(top = 8.dp)) {
            // A new host for each choice, so each starts from page 1.
            key(library, transition) {
                if (library == 0) {
                    NavigationComposePages(slide = transition == 0)
                } else {
                    Navigation3Pages(slide = transition == 0)
                }
            }
        }
    }
}

/** The pages of NAV-20 in a Navigation Compose NavHost, which takes one transition for each of the four moves. */
@Composable
private fun NavigationComposePages(slide: Boolean) {
    val navController = rememberNavController()
    val slideSpec = tween<IntOffset>(TransitionMillis)
    val fadeSpec = tween<Float>(TransitionMillis)

    NavHost(
        navController = navController,
        startDestination = "page/{number}",
        modifier = Modifier.fillMaxSize().testTag("NAV-20-host-navigation-compose"),
        enterTransition = { if (slide) slideIntoContainer(SlideDirection.Start, slideSpec) else fadeIn(fadeSpec) },
        exitTransition = { if (slide) slideOutOfContainer(SlideDirection.Start, slideSpec) else fadeOut(fadeSpec) },
        popEnterTransition = { if (slide) slideIntoContainer(SlideDirection.End, slideSpec) else fadeIn(fadeSpec) },
        popExitTransition = { if (slide) slideOutOfContainer(SlideDirection.End, slideSpec) else fadeOut(fadeSpec) },
    ) {
        composable(
            route = "page/{number}",
            arguments = listOf(
                navArgument("number") {
                    type = NavType.IntType
                    defaultValue = 1
                },
            ),
        ) { entry ->
            val number = entry.arguments?.read { getIntOrNull("number") } ?: 1
            TransitionPage(
                number = number,
                onNext = { navController.navigate("page/${number + 1}") },
                onBack = if (number > 1) {
                    { navController.popBackStack() }
                } else {
                    null
                },
            )
        }
    }
}

/** The same pages in a Navigation 3 NavDisplay, which takes one transition pair for forward and one for back. */
@Composable
private fun Navigation3Pages(slide: Boolean) {
    val backStack = remember { mutableStateListOf(1) }
    val slideSpec = tween<IntOffset>(TransitionMillis)
    val fadeSpec = tween<Float>(TransitionMillis)

    NavDisplay(
        backStack = backStack,
        modifier = Modifier.fillMaxSize().testTag("NAV-20-host-navigation-3"),
        onBack = { backStack.removeLastOrNull() },
        transitionSpec = {
            if (slide) {
                slideIntoContainer(SlideDirection.Start, slideSpec) togetherWith slideOutOfContainer(SlideDirection.Start, slideSpec)
            } else {
                fadeIn(fadeSpec) togetherWith fadeOut(fadeSpec)
            }
        },
        popTransitionSpec = {
            if (slide) {
                slideIntoContainer(SlideDirection.End, slideSpec) togetherWith slideOutOfContainer(SlideDirection.End, slideSpec)
            } else {
                fadeIn(fadeSpec) togetherWith fadeOut(fadeSpec)
            }
        },
        // The transition the back gesture drives while the finger is still down.
        predictivePopTransitionSpec = {
            if (slide) {
                slideIntoContainer(SlideDirection.End, slideSpec) togetherWith slideOutOfContainer(SlideDirection.End, slideSpec)
            } else {
                fadeIn(fadeSpec) togetherWith fadeOut(fadeSpec)
            }
        },
        entryProvider = { number ->
            NavEntry(key = number) {
                TransitionPage(
                    number = number,
                    onNext = { backStack.add(number + 1) },
                    onBack = if (number > 1) {
                        { backStack.removeLastOrNull() }
                    } else {
                        null
                    },
                )
            }
        },
    )
}

@Composable
private fun TransitionPage(number: Int, onNext: () -> Unit, onBack: (() -> Unit)?) {
    val scheme = MaterialTheme.colorScheme
    val color = when (number % 3) {
        1 -> scheme.primaryContainer
        2 -> scheme.tertiaryContainer
        else -> scheme.surfaceContainerHighest
    }
    Surface(color = color, modifier = Modifier.fillMaxSize().testTag("NAV-20-page-$number")) {
        Column(
            modifier = Modifier.padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp, Alignment.CenterVertically),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text(text = "Page $number", style = MaterialTheme.typography.headlineMedium)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                if (onBack != null) {
                    OutlinedButton(onClick = onBack, modifier = Modifier.testTag("NAV-20-back")) {
                        Text(text = "Back")
                    }
                }
                Button(onClick = onNext, modifier = Modifier.testTag("NAV-20-next")) {
                    Text(text = "Open page ${number + 1}")
                }
            }
        }
    }
}

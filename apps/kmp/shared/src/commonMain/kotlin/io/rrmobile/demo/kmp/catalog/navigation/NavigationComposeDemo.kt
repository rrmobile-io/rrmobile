package io.rrmobile.demo.kmp.catalog.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.remember
import androidx.navigation.NavController
import androidx.navigation.NavDestination.Companion.hierarchy
import androidx.navigation.NavGraph.Companion.findStartDestination
import androidx.navigation.NavHostController
import androidx.navigation.NavType
import androidx.navigation.NavUri
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.navigation
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import androidx.navigation.navDeepLink
import androidx.savedstate.SavedState
import androidx.savedstate.read

/** The routes of the Navigation Compose app. A graph has a route too; its pages are under it. */
private object DemoRoutes {
    const val HomeGraph = "home"
    const val Home = "home/start"
    const val Item = "home/item/{number}"

    // A graph inside the home graph: the three steps of a checkout.
    const val CheckoutGraph = "home/checkout"
    const val Address = "home/checkout/address"
    const val Payment = "home/checkout/payment"
    const val Done = "home/checkout/done"

    const val SearchGraph = "search"
    const val Search = "search/start"
    const val Result = "search/result/{number}"

    const val ProfileGraph = "profile"
    const val Profile = "profile/start"
    const val Order = "profile/orders/{number}"

    // The pattern the library matches a link against. DemoDeepLink fits it, with number = 7.
    const val OrderLink = "rrmobile://demo/orders/{number}"
}

private val DemoTab.graph: String
    get() = when (this) {
        DemoTab.Home -> DemoRoutes.HomeGraph
        DemoTab.Search -> DemoRoutes.SearchGraph
        DemoTab.Profile -> DemoRoutes.ProfileGraph
    }

/** A route pattern with its arguments filled in: "home/item/{number}" and number = 2 give "home/item/2". */
private fun screenName(route: String?, arguments: SavedState?): String {
    val pattern = route ?: return "no route"
    return if (arguments != null && "{number}" in pattern) {
        pattern.replace("{number}", arguments.number(orElse = 0).toString())
    } else {
        pattern
    }
}

/** The argument "number" of a page, which the library keeps in the entry's saved state. */
private fun SavedState?.number(orElse: Int): Int = this?.read { getIntOrNull("number") } ?: orElse

/**
 * Moves to a tab the way the Navigation documentation does it: the stack of the tab being left is
 * saved, and the stack of the tab being opened is restored. That is what gives each tab a back
 * stack of its own.
 */
private fun NavHostController.switchTo(tab: DemoTab) {
    navigate(tab.graph) {
        popUpTo(graph.findStartDestination().id) { saveState = true }
        launchSingleTop = true
        restoreState = true
    }
}

/**
 * NAV-19 with Navigation Compose, on a screen of its own: a small app with three tabs. Its pages
 * push, pop and replace, enter and leave a nested graph, and open a deep link.
 */
@Composable
fun NavigationComposeDemoScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    val navController = rememberNavController()
    val entry by navController.currentBackStackEntryAsState()

    // What a recorder would hear: one call for each screen change.
    val changes = remember { mutableStateListOf<String>() }
    DisposableEffect(navController) {
        val listener = NavController.OnDestinationChangedListener { _, destination, arguments ->
            changes += screenName(destination.route, arguments)
        }
        navController.addOnDestinationChangedListener(listener)
        onDispose { navController.removeOnDestinationChangedListener(listener) }
    }

    val tab = DemoTab.entries.firstOrNull { tab ->
        entry?.destination?.hierarchy?.any { it.route == tab.graph } == true
    } ?: DemoTab.Home
    val previous = navController.previousBackStackEntry

    fun pop() {
        navController.popBackStack()
    }

    fun openDeepLink() {
        // The link belongs to the Profile tab, so that tab is opened first. Then the library
        // matches the link against the patterns in the graph and opens the page that fits.
        navController.switchTo(DemoTab.Profile)
        navController.navigate(NavUri(DemoDeepLink))
    }

    NavDemoShell(
        title = "Navigation Compose",
        tab = tab,
        onTab = { navController.switchTo(it) },
        screen = screenName(entry?.destination?.route, entry?.arguments),
        under = if (previous == null) {
            "Nothing under it"
        } else {
            "Under it: ${screenName(previous.destination.route, previous.arguments)}"
        },
        changes = changes,
        onBack = onBack,
        onOpenSettings = onOpenSettings,
    ) {
        NavHost(navController = navController, startDestination = DemoRoutes.HomeGraph) {
            navigation(startDestination = DemoRoutes.Home, route = DemoRoutes.HomeGraph) {
                composable(DemoRoutes.Home) {
                    DemoPage(
                        name = "Home",
                        detail = "Route home/start, the first page of the graph \"home\".",
                        tone = 0,
                        actions = listOf(
                            PageAction(label = "Push: open item 1", tag = "push") {
                                navController.navigate("home/item/1")
                            },
                            PageAction(label = "Nested graph: start the checkout", tag = "nested") {
                                navController.navigate(DemoRoutes.CheckoutGraph)
                            },
                            PageAction(label = "Deep link: $DemoDeepLink", tag = "deep-link") { openDeepLink() },
                        ),
                    )
                }
                composable(
                    route = DemoRoutes.Item,
                    arguments = listOf(navArgument("number") { type = NavType.IntType }),
                ) { itemEntry ->
                    val number = itemEntry.arguments.number(orElse = 1)
                    DemoPage(
                        name = "Item $number",
                        detail = "Route home/item/{number}, with number = $number.",
                        tone = number,
                        actions = listOf(
                            PageAction(label = "Push: open item ${number + 1}", tag = "push") {
                                navController.navigate("home/item/${number + 1}")
                            },
                            PageAction(label = "Replace: item ${number + 1} takes this page's place", tag = "replace") {
                                navController.navigate("home/item/${number + 1}") {
                                    popUpTo(DemoRoutes.Item) { inclusive = true }
                                }
                            },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
                navigation(startDestination = DemoRoutes.Address, route = DemoRoutes.CheckoutGraph) {
                    composable(DemoRoutes.Address) {
                        DemoPage(
                            name = "Checkout, step 1 of 3",
                            detail = "Route home/checkout/address, the first page of the nested graph \"home/checkout\".",
                            tone = 1,
                            actions = listOf(
                                PageAction(label = "Push: next step", tag = "push") {
                                    navController.navigate(DemoRoutes.Payment)
                                },
                                PageAction(label = "Pop: go back", tag = "pop") { pop() },
                            ),
                        )
                    }
                    composable(DemoRoutes.Payment) {
                        DemoPage(
                            name = "Checkout, step 2 of 3",
                            detail = "Route home/checkout/payment.",
                            tone = 2,
                            actions = listOf(
                                PageAction(label = "Push: next step", tag = "push") {
                                    navController.navigate(DemoRoutes.Done)
                                },
                                PageAction(label = "Pop: go back", tag = "pop") { pop() },
                            ),
                        )
                    }
                    composable(DemoRoutes.Done) {
                        DemoPage(
                            name = "Checkout, step 3 of 3",
                            detail = "Route home/checkout/done. Leaving pops the whole graph, all three steps at once.",
                            tone = 0,
                            actions = listOf(
                                PageAction(label = "Leave the nested graph", tag = "leave") {
                                    navController.popBackStack(route = DemoRoutes.CheckoutGraph, inclusive = true)
                                },
                                PageAction(label = "Pop: go back", tag = "pop") { pop() },
                            ),
                        )
                    }
                }
            }
            navigation(startDestination = DemoRoutes.Search, route = DemoRoutes.SearchGraph) {
                composable(DemoRoutes.Search) {
                    DemoPage(
                        name = "Search",
                        detail = "Route search/start, the first page of the graph \"search\".",
                        tone = 0,
                        actions = listOf(
                            PageAction(label = "Push: open result 1", tag = "push") {
                                navController.navigate("search/result/1")
                            },
                            PageAction(label = "Deep link: $DemoDeepLink", tag = "deep-link") { openDeepLink() },
                        ),
                    )
                }
                composable(
                    route = DemoRoutes.Result,
                    arguments = listOf(navArgument("number") { type = NavType.IntType }),
                ) { resultEntry ->
                    val number = resultEntry.arguments.number(orElse = 1)
                    DemoPage(
                        name = "Result $number",
                        detail = "Route search/result/{number}, with number = $number.",
                        tone = number,
                        actions = listOf(
                            PageAction(label = "Push: open result ${number + 1}", tag = "push") {
                                navController.navigate("search/result/${number + 1}")
                            },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
            }
            navigation(startDestination = DemoRoutes.Profile, route = DemoRoutes.ProfileGraph) {
                composable(DemoRoutes.Profile) {
                    DemoPage(
                        name = "Profile",
                        detail = "Route profile/start, the first page of the graph \"profile\".",
                        tone = 0,
                        actions = listOf(
                            PageAction(label = "Push: open order 1", tag = "push") {
                                navController.navigate("profile/orders/1")
                            },
                            PageAction(label = "Deep link: $DemoDeepLink", tag = "deep-link") { openDeepLink() },
                        ),
                    )
                }
                composable(
                    route = DemoRoutes.Order,
                    arguments = listOf(navArgument("number") { type = NavType.IntType }),
                    deepLinks = listOf(navDeepLink { uriPattern = DemoRoutes.OrderLink }),
                ) { orderEntry ->
                    val number = orderEntry.arguments.number(orElse = 1)
                    DemoPage(
                        name = "Order $number",
                        detail = "Route profile/orders/{number}, with number = $number. " +
                            "A link that fits ${DemoRoutes.OrderLink} opens this page.",
                        tone = number,
                        actions = listOf(
                            PageAction(label = "Push: open order ${number + 1}", tag = "push") {
                                navController.navigate("profile/orders/${number + 1}")
                            },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
            }
        }
    }
}

package io.rrmobile.demo.kmp.catalog.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.navigation3.runtime.NavKey
import androidx.navigation3.runtime.deeplink.DeepLinkUri
import androidx.navigation3.runtime.entryProvider
import androidx.navigation3.runtime.rememberNavBackStack
import androidx.navigation3.runtime.rememberSaveableStateHolderNavEntryDecorator
import androidx.navigation3.ui.NavDisplay
import androidx.savedstate.serialization.SavedStateConfiguration
import io.rrmobile.demo.kmp.platform.BackHandler
import kotlinx.serialization.ExperimentalSerializationApi
import kotlinx.serialization.Serializable
import kotlinx.serialization.modules.SerializersModule
import kotlinx.serialization.modules.polymorphic

/**
 * The pages of the Navigation 3 app. Navigation 3 has no routes and no graphs: a page is a key, and
 * the back stack is a list of keys that the app owns. The keys are saved with the back stack, so
 * they are @Serializable.
 */
@Serializable
internal sealed interface DemoKey : NavKey {
    @Serializable
    data object Home : DemoKey

    @Serializable
    data class Item(val number: Int) : DemoKey

    /** The three steps of the checkout. What Navigation Compose does with a nested graph is done here with this type. */
    @Serializable
    sealed interface Checkout : DemoKey

    @Serializable
    data object Address : Checkout

    @Serializable
    data object Payment : Checkout

    @Serializable
    data object Done : Checkout

    @Serializable
    data object Search : DemoKey

    @Serializable
    data class Result(val number: Int) : DemoKey

    @Serializable
    data object Profile : DemoKey

    @Serializable
    data class Order(val number: Int) : DemoKey
}

/**
 * How the back stacks are saved. Only Android can find a key's serializer from its class by
 * itself, so the keys are named here: every kind of DemoKey can be in a list of NavKey.
 */
@OptIn(ExperimentalSerializationApi::class)
private val DemoKeys = SavedStateConfiguration {
    serializersModule = SerializersModule {
        polymorphic(NavKey::class) { subclassesOfSealed<DemoKey>() }
    }
}

/**
 * The app reads the link and says which keys it stands for, with no pattern to match it against:
 * rrmobile://demo/orders/7 is the Profile page with order 7 on top of it.
 */
private fun keysFor(link: DeepLinkUri): List<DemoKey>? {
    if (link.getScheme() != "rrmobile" || link.getAuthority() != "demo") return null
    val segments = link.getPathSegments()
    if (segments.size != 2 || segments[0] != "orders") return null
    val number = segments[1].toIntOrNull() ?: return null
    return listOf(DemoKey.Profile, DemoKey.Order(number))
}

/**
 * NAV-19 with Navigation 3, on a screen of its own: the same small app as the Navigation Compose
 * one. Each tab has a list of keys, and every move is a change to one of the lists.
 */
@Composable
fun Navigation3DemoScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    val homeStack = rememberNavBackStack(DemoKeys, DemoKey.Home)
    val searchStack = rememberNavBackStack(DemoKeys, DemoKey.Search)
    val profileStack = rememberNavBackStack(DemoKeys, DemoKey.Profile)
    var tab by rememberSaveable { mutableStateOf(DemoTab.Home) }

    val stack = when (tab) {
        DemoTab.Home -> homeStack
        DemoTab.Search -> searchStack
        DemoTab.Profile -> profileStack
    }
    val current = stack.last()

    // What a recorder would see: the key on top of the shown list changes.
    val changes = remember { mutableStateListOf<String>() }
    LaunchedEffect(current) { changes += current.toString() }

    fun pop() {
        stack.removeLastOrNull()
    }

    fun openDeepLink() {
        val keys = keysFor(DeepLinkUri(DemoDeepLink)) ?: return
        profileStack.clear()
        profileStack.addAll(keys)
        tab = DemoTab.Profile
    }

    // NavDisplay takes the back gesture while its list has more than one key. On the first page
    // of the Search or Profile tab, back returns to the Home tab, as it does in the other app.
    BackHandler(enabled = tab != DemoTab.Home && stack.size == 1) { tab = DemoTab.Home }

    NavDemoShell(
        title = "Navigation 3",
        tab = tab,
        onTab = { tab = it },
        screen = current.toString(),
        under = "Back stack: ${stack.joinToString(" › ")}",
        changes = changes,
        onBack = onBack,
        onOpenSettings = onOpenSettings,
    ) {
        NavDisplay(
            backStack = stack,
            onBack = { pop() },
            entryDecorators = listOf(rememberSaveableStateHolderNavEntryDecorator()),
            entryProvider = entryProvider {
                entry<DemoKey.Home> {
                    DemoPage(
                        name = "Home",
                        detail = "Key Home, the first key of the Home tab's list.",
                        tone = 0,
                        actions = listOf(
                            PageAction(label = "Push: open item 1", tag = "push") { stack.add(DemoKey.Item(1)) },
                            PageAction(label = "Nested flow: start the checkout", tag = "nested") {
                                stack.add(DemoKey.Address)
                            },
                            PageAction(label = "Deep link: $DemoDeepLink", tag = "deep-link") { openDeepLink() },
                        ),
                    )
                }
                entry<DemoKey.Item> { key ->
                    DemoPage(
                        name = "Item ${key.number}",
                        detail = "Key $key.",
                        tone = key.number,
                        actions = listOf(
                            PageAction(label = "Push: open item ${key.number + 1}", tag = "push") {
                                stack.add(DemoKey.Item(key.number + 1))
                            },
                            PageAction(label = "Replace: item ${key.number + 1} takes this page's place", tag = "replace") {
                                stack[stack.lastIndex] = DemoKey.Item(key.number + 1)
                            },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
                entry<DemoKey.Address> {
                    DemoPage(
                        name = "Checkout, step 1 of 3",
                        detail = "Key Address. There are no graphs here: the checkout is three keys of one type.",
                        tone = 1,
                        actions = listOf(
                            PageAction(label = "Push: next step", tag = "push") { stack.add(DemoKey.Payment) },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
                entry<DemoKey.Payment> {
                    DemoPage(
                        name = "Checkout, step 2 of 3",
                        detail = "Key Payment.",
                        tone = 2,
                        actions = listOf(
                            PageAction(label = "Push: next step", tag = "push") { stack.add(DemoKey.Done) },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
                entry<DemoKey.Done> {
                    DemoPage(
                        name = "Checkout, step 3 of 3",
                        detail = "Key Done. Leaving removes every checkout key from the list, all three steps at once.",
                        tone = 0,
                        actions = listOf(
                            PageAction(label = "Leave the nested flow", tag = "leave") {
                                stack.removeAll { it is DemoKey.Checkout }
                            },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
                entry<DemoKey.Search> {
                    DemoPage(
                        name = "Search",
                        detail = "Key Search, the first key of the Search tab's list.",
                        tone = 0,
                        actions = listOf(
                            PageAction(label = "Push: open result 1", tag = "push") { stack.add(DemoKey.Result(1)) },
                            PageAction(label = "Deep link: $DemoDeepLink", tag = "deep-link") { openDeepLink() },
                        ),
                    )
                }
                entry<DemoKey.Result> { key ->
                    DemoPage(
                        name = "Result ${key.number}",
                        detail = "Key $key.",
                        tone = key.number,
                        actions = listOf(
                            PageAction(label = "Push: open result ${key.number + 1}", tag = "push") {
                                stack.add(DemoKey.Result(key.number + 1))
                            },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
                entry<DemoKey.Profile> {
                    DemoPage(
                        name = "Profile",
                        detail = "Key Profile, the first key of the Profile tab's list.",
                        tone = 0,
                        actions = listOf(
                            PageAction(label = "Push: open order 1", tag = "push") { stack.add(DemoKey.Order(1)) },
                            PageAction(label = "Deep link: $DemoDeepLink", tag = "deep-link") { openDeepLink() },
                        ),
                    )
                }
                entry<DemoKey.Order> { key ->
                    DemoPage(
                        name = "Order ${key.number}",
                        detail = "Key $key. The app reads a link such as $DemoDeepLink and builds the list " +
                            "Profile, Order by hand.",
                        tone = key.number,
                        actions = listOf(
                            PageAction(label = "Push: open order ${key.number + 1}", tag = "push") {
                                stack.add(DemoKey.Order(key.number + 1))
                            },
                            PageAction(label = "Pop: go back", tag = "pop") { pop() },
                        ),
                    )
                }
            },
        )
    }
}

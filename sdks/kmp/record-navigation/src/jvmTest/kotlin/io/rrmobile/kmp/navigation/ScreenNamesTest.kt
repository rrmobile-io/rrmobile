package io.rrmobile.kmp.navigation

import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.runComposeUiTest
import androidx.navigation.NavHostController
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.dialog
import androidx.navigation.compose.navigation
import androidx.navigation.compose.rememberNavController
import androidx.navigation.toRoute
import kotlinx.serialization.Serializable
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

@Serializable
private data class Order(
    val number: Int,
)

/** The artifact `record-navigation` (feature spec 013, rules 51 to 56). */
@OptIn(ExperimentalTestApi::class)
class ScreenNamesTest {
    private val names = ArrayList<String>()
    private val before = ScreenNames.sink

    @BeforeTest
    fun collect() {
        ScreenNames.sink = { names += it }
    }

    @AfterTest
    fun restore() {
        ScreenNames.sink = before
    }

    @androidx.compose.runtime.Composable
    private fun Shop(controller: NavHostController) {
        NavHost(controller, startDestination = "home") {
            composable("home") { BasicText("home") }
            composable("product/{id}") { BasicText("product ${it.savedStateHandle.get<String>("id")}") }
            dialog("confirm") { BasicText("sure?") }
            navigation(startDestination = "cart", route = "checkout") {
                composable("cart") { BasicText("cart") }
            }
            composable<Order> { BasicText("order ${it.toRoute<Order>().number}") }
        }
    }

    @Test
    fun eachDestinationNamesTheScreenByItsRouteAsDeclaredNeverByAnArgumentsValue() =
        runComposeUiTest {
            lateinit var controller: NavHostController
            setContent {
                controller = rememberNavController()
                RRScreenNames(controller)
                Shop(controller)
            }
            waitForIdle()
            assertEquals(listOf("home"), names)

            runOnUiThread { controller.navigate("product/4242") }
            waitForIdle()
            assertEquals(listOf("home", "product/{id}"), names)
            assertFalse(names.any { "4242" in it })

            runOnUiThread { controller.popBackStack() }
            waitForIdle()
            assertEquals(listOf("home", "product/{id}", "home"), names)
        }

    @Test
    fun aDestinationInANestedGraphHasItsOwnRoute() =
        runComposeUiTest {
            lateinit var controller: NavHostController
            setContent {
                controller = rememberNavController()
                RRScreenNames(controller)
                Shop(controller)
            }
            waitForIdle()
            runOnUiThread { controller.navigate("checkout") }
            waitForIdle()
            assertEquals("cart", names.last())
        }

    @Test
    fun aRouteThatIsAClassIsNamedByNavigationsPatternWithoutItsValues() =
        runComposeUiTest {
            lateinit var controller: NavHostController
            setContent {
                controller = rememberNavController()
                RRScreenNames(controller)
                Shop(controller)
            }
            waitForIdle()
            runOnUiThread { controller.navigate(Order(987654)) }
            waitForIdle()
            val name = names.last()
            assertTrue(name.endsWith("Order/{number}"), name)
            assertFalse("987654" in name)
        }

    @Test
    fun theNameFunctionChoosesAndNullKeepsTheCurrentName() =
        runComposeUiTest {
            lateinit var controller: NavHostController
            setContent {
                controller = rememberNavController()
                RRScreenNames(controller) { entry ->
                    when (entry.destination.route) {
                        "confirm" -> null
                        "home" -> "Home"
                        else -> entry.destination.route
                    }
                }
                Shop(controller)
            }
            waitForIdle()
            runOnUiThread { controller.navigate("confirm") }
            waitForIdle()
            // The dialog is a destination, and stays unnamed.
            assertEquals(listOf("Home"), names)
        }

    @Test
    fun aNameFunctionThatThrowsKeepsTheNameAndTheNavigationGoesOn() =
        runComposeUiTest {
            lateinit var controller: NavHostController
            setContent {
                controller = rememberNavController()
                RRScreenNames(controller) { throw IllegalStateException("no name") }
                Shop(controller)
            }
            waitForIdle()
            runOnUiThread { controller.navigate("product/1") }
            waitForIdle()
            assertEquals(emptyList(), names)
            assertEquals("product/{id}", controller.currentDestination?.route)
        }

    @Test
    fun itStopsWhenItLeavesTheComposition() =
        runComposeUiTest {
            lateinit var controller: NavHostController
            var on by mutableStateOf(true)
            setContent {
                controller = rememberNavController()
                if (on) RRScreenNames(controller)
                Shop(controller)
            }
            waitForIdle()
            on = false
            waitForIdle()
            runOnUiThread { controller.navigate("product/1") }
            waitForIdle()
            assertEquals(listOf("home"), names)
        }

    @Test
    fun outsideACompositionItNamesAtOnceAndUntilItIsStopped() =
        runComposeUiTest {
            lateinit var controller: NavHostController
            setContent {
                controller = rememberNavController()
                Shop(controller)
            }
            waitForIdle()
            var stop = io.rrmobile.kmp.StopHandle {}
            runOnUiThread { stop = controller.recordScreenNames() }
            // The first name comes from the destination the controller is on.
            assertEquals(listOf("home"), names)

            runOnUiThread { controller.navigate("product/1") }
            waitForIdle()
            assertEquals(listOf("home", "product/{id}"), names)

            runOnUiThread {
                stop()
                controller.navigate("confirm")
            }
            waitForIdle()
            assertEquals(listOf("home", "product/{id}"), names)
        }
}

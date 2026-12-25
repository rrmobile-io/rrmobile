package io.rrmobile.kmp.compose

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.getUnclippedBoundsInRoot
import androidx.compose.ui.test.onNodeWithTag
import androidx.compose.ui.test.runComposeUiTest
import androidx.compose.ui.unit.dp
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals

/** `RRScreenName` (feature spec 013, rules 47 to 50). */
@OptIn(ExperimentalTestApi::class)
class ScreenNameTest {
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

    @Test
    fun itNamesTheScreenWhenItEntersAndEachTimeTheNameChanges() =
        runComposeUiTest {
            var name by mutableStateOf("Checkout")
            var other by mutableStateOf(0)
            setContent {
                RRScreenName(name)
                BasicText("count $other")
            }
            waitForIdle()
            assertEquals(listOf("Checkout"), names)

            // A recomposition with the same name sets nothing.
            other = 1
            waitForIdle()
            assertEquals(listOf("Checkout"), names)

            name = "Payment"
            waitForIdle()
            assertEquals(listOf("Checkout", "Payment"), names)
        }

    @Test
    fun leavingSetsNothingAndAScreenThatStayedComposedIsNotNamedAgain() =
        runComposeUiTest {
            var sheet by mutableStateOf(false)
            setContent {
                RRScreenName("Checkout")
                if (sheet) RRScreenName("Payment")
            }
            waitForIdle()
            sheet = true
            waitForIdle()
            sheet = false
            waitForIdle()
            // Rule 48: no third name. The app sets it when it matters.
            assertEquals(listOf("Checkout", "Payment"), names)
        }

    @Test
    fun aScreenThatIsComposedAgainNamesItselfAgain() =
        runComposeUiTest {
            var screen by mutableStateOf("a")
            setContent {
                if (screen == "a") RRScreenName("Checkout") else RRScreenName("Payment")
            }
            waitForIdle()
            screen = "b"
            waitForIdle()
            screen = "a"
            waitForIdle()
            assertEquals(listOf("Checkout", "Payment", "Checkout"), names)
        }

    @Test
    fun itChangesNothingOnScreen() =
        runComposeUiTest {
            setContent {
                Box(Modifier.testTag("box")) {
                    RRScreenName("Checkout")
                    Box(Modifier.size(40.dp, 20.dp))
                }
            }
            val bounds = onNodeWithTag("box").getUnclippedBoundsInRoot()
            assertEquals(40.dp, bounds.right - bounds.left)
            assertEquals(20.dp, bounds.bottom - bounds.top)
        }

    @Test
    fun aSinkThatThrowsDoesNotBreakTheComposition() =
        runComposeUiTest {
            ScreenNames.sink = { throw IllegalStateException("no recording") }
            setContent {
                RRScreenName("Checkout")
                BasicText("shown", Modifier.testTag("text"))
            }
            onNodeWithTag("text").assertExists()
        }
}

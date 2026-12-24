package io.rrmobile.demo.kmp.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.navigation.ExperimentalBrowserHistoryApi
import androidx.navigation.NavHostController
import androidx.navigation.bindToBrowserNavigation

@OptIn(ExperimentalBrowserHistoryApi::class)
@Composable
internal actual fun BindBrowserNavigation(navController: NavHostController) {
    LaunchedEffect(navController) {
        // The address is written here, as "#" and the route. With no function of its own the
        // library would also read the address when the page opens and open that route, but the
        // entry point already reads it, as a TestLink, and the screen would open twice.
        navController.bindToBrowserNavigation { entry -> "#" + entry.destination.route.orEmpty() }
    }
}

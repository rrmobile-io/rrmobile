package io.rrmobile.demo.kmp.navigation

import androidx.compose.runtime.Composable
import androidx.navigation.NavHostController

/**
 * Ties the app's navigation to the browser's history (catalog row NAV-K05): the route of the
 * screen on top goes after the # of the address, and the browser's back and forward buttons move
 * through the back stack. It does nothing on the other targets, which have no address.
 *
 * Call it after the NavHost, so the graph is there when the browser asks for a screen.
 */
@Composable
internal expect fun BindBrowserNavigation(navController: NavHostController)

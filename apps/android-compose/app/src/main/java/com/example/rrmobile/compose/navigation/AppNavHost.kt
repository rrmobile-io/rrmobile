package com.example.rrmobile.compose.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import com.example.rrmobile.compose.catalog.CatalogScreen
import com.example.rrmobile.compose.catalog.text.TextSectionScreen
import com.example.rrmobile.compose.home.HomeScreen
import com.example.rrmobile.compose.settings.SettingsSheet
import com.example.rrmobile.compose.shop.ShopComingSoonScreen
import com.example.rrmobile.compose.shop.login.LoginScreen

object Routes {
    const val Home = "home"
    const val ShopLogin = "shop/login"
    const val ShopHome = "shop/home"
    const val Catalog = "catalog"
    const val CatalogText = "catalog/text"
}

/**
 * Top-level navigation, built with Navigation Compose.
 * The shop flow moves to Navigation 3 in batch 1, so both libraries get recorded.
 */
@Composable
fun AppNavHost() {
    val navController = rememberNavController()
    var showSettings by rememberSaveable { mutableStateOf(false) }
    val openSettings = { showSettings = true }
    val goBack: () -> Unit = { navController.popBackStack() }

    NavHost(navController = navController, startDestination = Routes.Home) {
        composable(Routes.Home) {
            HomeScreen(
                onOpenShop = { navController.navigate(Routes.ShopLogin) },
                onOpenCatalog = { navController.navigate(Routes.Catalog) },
                onOpenSettings = openSettings,
            )
        }
        composable(Routes.ShopLogin) {
            LoginScreen(
                onBack = goBack,
                onLoggedIn = { navController.navigate(Routes.ShopHome) },
                onOpenSettings = openSettings,
            )
        }
        composable(Routes.ShopHome) {
            ShopComingSoonScreen(
                onBack = goBack,
                onOpenSettings = openSettings,
            )
        }
        composable(Routes.Catalog) {
            CatalogScreen(
                onBack = goBack,
                onOpenSection = { route -> navController.navigate(route) },
                onOpenSettings = openSettings,
            )
        }
        composable(Routes.CatalogText) {
            TextSectionScreen(
                onBack = goBack,
                onOpenSettings = openSettings,
            )
        }
    }

    if (showSettings) {
        SettingsSheet(onDismiss = { showSettings = false })
    }
}

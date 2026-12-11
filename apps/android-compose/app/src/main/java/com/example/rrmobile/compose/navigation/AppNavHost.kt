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
import com.example.rrmobile.compose.catalog.buttons.ButtonsSectionScreen
import com.example.rrmobile.compose.catalog.input.TextInputSectionScreen
import com.example.rrmobile.compose.catalog.selection.SelectionSectionScreen
import com.example.rrmobile.compose.catalog.surfaces.SurfacesSectionScreen
import com.example.rrmobile.compose.catalog.text.TextSectionScreen
import com.example.rrmobile.compose.home.HomeScreen
import com.example.rrmobile.compose.settings.SettingsSheet
import com.example.rrmobile.compose.shop.ShopFlow

object Routes {
    const val Home = "home"
    const val Shop = "shop"
    const val Catalog = "catalog"
    const val CatalogText = "catalog/text"
    const val CatalogInput = "catalog/input"
    const val CatalogButtons = "catalog/buttons"
    const val CatalogSelection = "catalog/selection"
    const val CatalogSurfaces = "catalog/surfaces"
}

/**
 * Top-level navigation, built with Navigation Compose.
 * The shop is one destination here and runs its own screens with Navigation 3 (see ShopFlow),
 * so a recorder is tested against both libraries (decision 12).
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
                onOpenShop = { navController.navigate(Routes.Shop) },
                onOpenCatalog = { navController.navigate(Routes.Catalog) },
                onOpenSettings = openSettings,
            )
        }
        composable(Routes.Shop) {
            ShopFlow(
                onExit = goBack,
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
        composable(Routes.CatalogInput) {
            TextInputSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogButtons) {
            ButtonsSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogSelection) {
            SelectionSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogSurfaces) {
            SurfacesSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
    }

    if (showSettings) {
        SettingsSheet(onDismiss = { showSettings = false })
    }
}

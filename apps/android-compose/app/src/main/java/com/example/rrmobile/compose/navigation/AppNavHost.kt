package com.example.rrmobile.compose.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import com.example.rrmobile.compose.catalog.CatalogScreen
import com.example.rrmobile.compose.catalog.animation.AnimationSectionScreen
import com.example.rrmobile.compose.catalog.buttons.ButtonsSectionScreen
import com.example.rrmobile.compose.catalog.gestures.GesturesSectionScreen
import com.example.rrmobile.compose.catalog.graphics.GraphicsSectionScreen
import com.example.rrmobile.compose.catalog.input.TextInputSectionScreen
import com.example.rrmobile.compose.catalog.layout.LayoutSectionScreen
import com.example.rrmobile.compose.catalog.layout.WindowInsetsScreen
import com.example.rrmobile.compose.catalog.navigation.Navigation3DemoScreen
import com.example.rrmobile.compose.catalog.navigation.NavigationComposeDemoScreen
import com.example.rrmobile.compose.catalog.navigation.NavigationSectionScreen
import com.example.rrmobile.compose.catalog.navigation.NavigationSuiteScreen
import com.example.rrmobile.compose.catalog.navigation.PaneScaffoldsScreen
import com.example.rrmobile.compose.catalog.overlays.OverlaysSectionScreen
import com.example.rrmobile.compose.catalog.progress.ProgressSectionScreen
import com.example.rrmobile.compose.catalog.scrolling.CollapsingBarScreen
import com.example.rrmobile.compose.catalog.scrolling.LongListScreen
import com.example.rrmobile.compose.catalog.scrolling.ScrollingSectionScreen
import com.example.rrmobile.compose.catalog.sdk.SdkSectionScreen
import com.example.rrmobile.compose.catalog.sdk.StressTestScreen
import com.example.rrmobile.compose.catalog.selection.SelectionSectionScreen
import com.example.rrmobile.compose.catalog.surfaces.SurfacesSectionScreen
import com.example.rrmobile.compose.catalog.text.TextSectionScreen
import com.example.rrmobile.compose.catalog.theme.ThemeSectionScreen
import com.example.rrmobile.compose.catalog.unstructured.UnstructuredSectionScreen
import com.example.rrmobile.compose.catalog.unstructured.WebsiteScreen
import com.example.rrmobile.compose.home.HomeScreen
import com.example.rrmobile.compose.sdk.Recording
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
    const val CatalogLayout = "catalog/layout"
    const val CatalogScrolling = "catalog/scrolling"
    const val CatalogNavigation = "catalog/navigation"
    const val CatalogOverlays = "catalog/overlays"
    const val CatalogProgress = "catalog/progress"
    const val CatalogGraphics = "catalog/graphics"
    const val CatalogAnimation = "catalog/animation"
    const val CatalogGestures = "catalog/gestures"
    const val CatalogUnstructured = "catalog/no-structure"
    const val CatalogTheme = "catalog/theme"
    const val CatalogSdk = "catalog/sdk"

    // Demos that need the whole window have a screen of their own, opened from their catalog row.
    const val DemoInsets = "catalog/layout/insets"
    const val DemoLongList = "catalog/scrolling/long-list"
    const val DemoCollapsingBar = "catalog/scrolling/collapsing-bar"
    const val DemoNavigationSuite = "catalog/navigation/navigation-suite"
    const val DemoPaneScaffolds = "catalog/navigation/pane-scaffolds"
    const val DemoNavigationCompose = "catalog/navigation/navigation-compose"
    const val DemoNavigation3 = "catalog/navigation/navigation-3"
    const val DemoStressTest = "catalog/sdk/stress-test"
    const val DemoWebsite = "catalog/no-structure/website"
}

/**
 * Top-level navigation, built with Navigation Compose.
 * The shop is one destination here and runs its own screens with Navigation 3 (see ShopFlow),
 * so a recorder is tested against both libraries (decision 12).
 *
 * The recorder cannot see navigation inside one activity, so each destination's route is given
 * to it as the screen name. The shop names its own screens (see ShopFlow).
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
        composable(Routes.CatalogLayout) {
            LayoutSectionScreen(
                onBack = goBack,
                onOpenSettings = openSettings,
                onOpenInsets = { navController.navigate(Routes.DemoInsets) },
            )
        }
        composable(Routes.DemoInsets) {
            WindowInsetsScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogScrolling) {
            ScrollingSectionScreen(
                onBack = goBack,
                onOpenSettings = openSettings,
                onOpenLongList = { navController.navigate(Routes.DemoLongList) },
                onOpenCollapsingBar = { navController.navigate(Routes.DemoCollapsingBar) },
            )
        }
        composable(Routes.DemoLongList) {
            LongListScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.DemoCollapsingBar) {
            CollapsingBarScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogNavigation) {
            NavigationSectionScreen(
                onBack = goBack,
                onOpenSettings = openSettings,
                onOpenNavigationSuite = { navController.navigate(Routes.DemoNavigationSuite) },
                onOpenPaneScaffolds = { navController.navigate(Routes.DemoPaneScaffolds) },
                onOpenNavigationCompose = { navController.navigate(Routes.DemoNavigationCompose) },
                onOpenNavigation3 = { navController.navigate(Routes.DemoNavigation3) },
            )
        }
        composable(Routes.DemoNavigationSuite) {
            NavigationSuiteScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.DemoPaneScaffolds) {
            PaneScaffoldsScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.DemoNavigationCompose) {
            NavigationComposeDemoScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.DemoNavigation3) {
            Navigation3DemoScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogOverlays) {
            OverlaysSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogProgress) {
            ProgressSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogGraphics) {
            GraphicsSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogAnimation) {
            AnimationSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogGestures) {
            GesturesSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogUnstructured) {
            UnstructuredSectionScreen(
                onBack = goBack,
                onOpenSettings = openSettings,
                onOpenWebsite = { navController.navigate(Routes.DemoWebsite) },
            )
        }
        composable(Routes.DemoWebsite) {
            WebsiteScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogTheme) {
            ThemeSectionScreen(onBack = goBack, onOpenSettings = openSettings)
        }
        composable(Routes.CatalogSdk) {
            SdkSectionScreen(
                onBack = goBack,
                onOpenSettings = openSettings,
                onOpenStressTest = { navController.navigate(Routes.DemoStressTest) },
            )
        }
        composable(Routes.DemoStressTest) {
            StressTestScreen(onBack = goBack, onOpenSettings = openSettings)
        }
    }

    // After the NavHost, so the first destination is known in the first composition and the
    // recording starts with its name, not with the activity's.
    val entry by navController.currentBackStackEntryAsState()
    val route = (entry ?: navController.currentBackStackEntry)?.destination?.route
    SideEffect {
        if (route != null && route != Routes.Shop) Recording.screen(route)
    }

    if (showSettings) {
        SettingsSheet(
            onDismiss = { showSettings = false },
            onOpenSdkControls = {
                showSettings = false
                navController.navigate(Routes.CatalogSdk) { launchSingleTop = true }
            },
        )
    }
}

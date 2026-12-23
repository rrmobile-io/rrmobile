package io.rrmobile.demo.kmp.navigation

import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.currentBackStackEntryAsState
import androidx.navigation.compose.rememberNavController
import io.rrmobile.demo.kmp.catalog.CatalogScreen
import io.rrmobile.demo.kmp.catalog.animation.AnimationSectionScreen
import io.rrmobile.demo.kmp.catalog.buttons.ButtonsSectionScreen
import io.rrmobile.demo.kmp.catalog.gestures.GesturesSectionScreen
import io.rrmobile.demo.kmp.catalog.graphics.GraphicsSectionScreen
import io.rrmobile.demo.kmp.catalog.input.TextInputSectionScreen
import io.rrmobile.demo.kmp.catalog.layout.LayoutSectionScreen
import io.rrmobile.demo.kmp.catalog.layout.WindowInsetsScreen
import io.rrmobile.demo.kmp.catalog.navigation.Navigation3DemoScreen
import io.rrmobile.demo.kmp.catalog.navigation.NavigationComposeDemoScreen
import io.rrmobile.demo.kmp.catalog.navigation.NavigationSectionScreen
import io.rrmobile.demo.kmp.catalog.navigation.NavigationSuiteScreen
import io.rrmobile.demo.kmp.catalog.navigation.PaneScaffoldsScreen
import io.rrmobile.demo.kmp.catalog.overlays.OverlaysSectionScreen
import io.rrmobile.demo.kmp.catalog.progress.ProgressSectionScreen
import io.rrmobile.demo.kmp.catalog.scrolling.CollapsingBarScreen
import io.rrmobile.demo.kmp.catalog.scrolling.LongListScreen
import io.rrmobile.demo.kmp.catalog.scrolling.ScrollingSectionScreen
import io.rrmobile.demo.kmp.catalog.sdk.SdkSectionScreen
import io.rrmobile.demo.kmp.catalog.sdk.StressTestScreen
import io.rrmobile.demo.kmp.catalog.selection.SelectionSectionScreen
import io.rrmobile.demo.kmp.catalog.surfaces.SurfacesSectionScreen
import io.rrmobile.demo.kmp.catalog.text.TextSectionScreen
import io.rrmobile.demo.kmp.catalog.theme.ThemeSectionScreen
import io.rrmobile.demo.kmp.catalog.unstructured.UnstructuredSectionScreen
import io.rrmobile.demo.kmp.catalog.unstructured.WebsiteScreen
import io.rrmobile.demo.kmp.home.HomeScreen
import io.rrmobile.demo.kmp.sdk.Recording
import io.rrmobile.demo.kmp.settings.SettingsSheet
import io.rrmobile.demo.kmp.shop.ShopFlow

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
fun AppNavHost(openShop: Boolean = false, openRoute: String? = null) {
    val navController = rememberNavController()
    // A test can name a catalog section in the launch intent (ViewsLink). It is opened once, over
    // the section list, so Back works as if a person had tapped their way there.
    var opened by rememberSaveable { mutableStateOf(false) }
    LaunchedEffect(openRoute) {
        if (openRoute != null && !opened) {
            opened = true
            navController.navigate(Routes.Catalog)
            if (openRoute != Routes.Catalog) navController.navigate(openRoute)
        }
    }
    var showSettings by rememberSaveable { mutableStateOf(false) }
    val openSettings = { showSettings = true }
    val goBack: () -> Unit = { navController.popBackStack() }


    // The website's demo starts on the shop, so its replay never shows home first.
    NavHost(navController = navController, startDestination = if (openShop) Routes.Shop else Routes.Home) {
        composable(Routes.Home) {
            HomeScreen(
                onOpenShop = { navController.navigate(Routes.Shop) },
                onOpenCatalog = { navController.navigate(Routes.Catalog) },
                onOpenSettings = openSettings,
            )
        }
        composable(Routes.Shop) {
            ShopFlow(
                // When the shop is the first screen, as in the website's demo, leaving it opens home.
                onExit = {
                    if (navController.previousBackStackEntry != null) {
                        navController.popBackStack()
                    } else {
                        navController.navigate(Routes.Home) { popUpTo(Routes.Shop) { inclusive = true } }
                    }
                },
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

    // On the web the browser's address and its back button follow the app (NAV-K05).
    BindBrowserNavigation(navController)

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

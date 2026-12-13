package com.example.rrmobile.compose.catalog

import com.example.rrmobile.compose.navigation.Routes

/**
 * One catalog section. The codes, titles and element counts match
 * work/android-compose-app/elements.md in the repo.
 *
 * @param route where the section lives, or null while it is not built yet
 * @param batch the build batch that adds the section
 */
data class CatalogSection(
    val code: String,
    val title: String,
    val elements: Int,
    val batch: Int,
    val route: String? = null,
)

val CatalogSections = listOf(
    CatalogSection(code = "TXT", title = "Text", elements = 13, batch = 0, route = Routes.CatalogText),
    CatalogSection(code = "INP", title = "Text input", elements = 14, batch = 3, route = Routes.CatalogInput),
    CatalogSection(code = "BTN", title = "Buttons", elements = 11, batch = 3, route = Routes.CatalogButtons),
    CatalogSection(code = "SEL", title = "Selection controls", elements = 10, batch = 3, route = Routes.CatalogSelection),
    CatalogSection(code = "SRF", title = "Surfaces and containers", elements = 11, batch = 3, route = Routes.CatalogSurfaces),
    CatalogSection(code = "LAY", title = "Layout", elements = 15, batch = 4, route = Routes.CatalogLayout),
    CatalogSection(code = "SCR", title = "Lists and scrolling", elements = 15, batch = 4, route = Routes.CatalogScrolling),
    CatalogSection(code = "NAV", title = "Navigation and app bars", elements = 21, batch = 4, route = Routes.CatalogNavigation),
    CatalogSection(code = "OVL", title = "Overlays", elements = 14, batch = 5, route = Routes.CatalogOverlays),
    CatalogSection(code = "PRG", title = "Progress and loading", elements = 4, batch = 5, route = Routes.CatalogProgress),
    CatalogSection(code = "GFX", title = "Images and graphics", elements = 13, batch = 5, route = Routes.CatalogGraphics),
    CatalogSection(code = "ANI", title = "Animation", elements = 10, batch = 5, route = Routes.CatalogAnimation),
    CatalogSection(code = "GES", title = "Gestures and input", elements = 11, batch = 6, route = Routes.CatalogGestures),
    CatalogSection(code = "PLC", title = "Content with no structure", elements = 10, batch = 6, route = Routes.CatalogUnstructured),
    CatalogSection(code = "THM", title = "Theme and conditions", elements = 7, batch = 6, route = Routes.CatalogTheme),
    CatalogSection(code = "SDK", title = "SDK controls", elements = 7, batch = 6, route = Routes.CatalogSdk),
)

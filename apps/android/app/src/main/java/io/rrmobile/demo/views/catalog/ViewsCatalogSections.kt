package io.rrmobile.demo.views.catalog

import androidx.fragment.app.Fragment
import io.rrmobile.demo.views.catalog.animation.AnimationSectionFragment
import io.rrmobile.demo.views.catalog.buttons.ButtonsSectionFragment
import io.rrmobile.demo.views.catalog.gestures.GesturesSectionFragment
import io.rrmobile.demo.views.catalog.graphics.GraphicsSectionFragment
import io.rrmobile.demo.views.catalog.input.TextInputSectionFragment
import io.rrmobile.demo.views.catalog.layout.LayoutSectionFragment
import io.rrmobile.demo.views.catalog.navigation.NavigationSectionFragment
import io.rrmobile.demo.views.catalog.overlays.OverlaysSectionFragment
import io.rrmobile.demo.views.catalog.progress.ProgressSectionFragment
import io.rrmobile.demo.views.catalog.scrolling.ScrollingSectionFragment
import io.rrmobile.demo.views.catalog.sdk.SdkSectionFragment
import io.rrmobile.demo.views.catalog.selection.SelectionSectionFragment
import io.rrmobile.demo.views.catalog.surfaces.SurfacesSectionFragment
import io.rrmobile.demo.views.catalog.text.TextSectionFragment
import io.rrmobile.demo.views.catalog.theme.ThemeSectionFragment
import io.rrmobile.demo.views.catalog.unstructured.UnstructuredSectionFragment

/**
 * One section of the Views catalog. The sections and their codes are those of the Compose
 * catalog, so a row such as TXT-01 shows the same thing on both sides.
 *
 * @param elements how many rows the section has
 * @param route the end of the screen name the recorder gets, such as "text" for "views/catalog/text"
 */
class ViewsCatalogSection(
    val code: String,
    val title: String,
    val elements: Int,
    val route: String,
    val create: () -> Fragment,
)

val ViewsCatalogSections = listOf(
    ViewsCatalogSection("TXT", "Text", 18, "text", ::TextSectionFragment),
    ViewsCatalogSection("INP", "Text input", 18, "input", ::TextInputSectionFragment),
    ViewsCatalogSection("BTN", "Buttons", 16, "buttons", ::ButtonsSectionFragment),
    ViewsCatalogSection("SEL", "Selection controls", 17, "selection", ::SelectionSectionFragment),
    ViewsCatalogSection("SRF", "Surfaces and containers", 16, "surfaces", ::SurfacesSectionFragment),
    ViewsCatalogSection("LAY", "Layout", 22, "layout", ::LayoutSectionFragment),
    ViewsCatalogSection("SCR", "Lists and scrolling", 23, "scrolling", ::ScrollingSectionFragment),
    ViewsCatalogSection("NAV", "Navigation and app bars", 25, "navigation", ::NavigationSectionFragment),
    ViewsCatalogSection("OVL", "Overlays", 20, "overlays", ::OverlaysSectionFragment),
    ViewsCatalogSection("PRG", "Progress and loading", 8, "progress", ::ProgressSectionFragment),
    ViewsCatalogSection("GFX", "Images and graphics", 22, "graphics", ::GraphicsSectionFragment),
    ViewsCatalogSection("ANI", "Animation", 18, "animation", ::AnimationSectionFragment),
    ViewsCatalogSection("GES", "Gestures and input", 15, "gestures", ::GesturesSectionFragment),
    ViewsCatalogSection("PLC", "Content with no structure", 13, "no-structure", ::UnstructuredSectionFragment),
    ViewsCatalogSection("THM", "Theme and conditions", 10, "theme", ::ThemeSectionFragment),
    ViewsCatalogSection("SDK", "SDK controls", 10, "sdk", ::SdkSectionFragment),
)

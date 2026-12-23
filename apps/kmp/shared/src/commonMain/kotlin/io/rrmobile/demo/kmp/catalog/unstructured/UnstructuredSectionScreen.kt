package io.rrmobile.demo.kmp.catalog.unstructured

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.SectionPage

/**
 * Catalog section PLC: content with no structure. Rows PLC-01 to PLC-10, without PLC-02 and
 * PLC-09, and the two rows only this app has, PLC-K01 and PLC-K02.
 *
 * Almost everything here draws itself where Compose cannot see: a view of the target's own
 * toolkit, a web page, a map, video and the camera. Each target shows its own, and a target that
 * has none shows a notice in the row, which keeps its place and its ID. Two libraries draw on a
 * Compose Canvas instead, the same way on every target: Compottie plays the Lottie file (PLC-07)
 * and Vico draws the chart (PLC-08).
 *
 * Nothing on the page moves or uses the camera until it is asked to. Views of the target's
 * toolkit take their text colors from the Compose theme, because they know nothing of it.
 *
 * The native views (PLC-01) are here. The web page, the map, the video, the camera, Lottie and
 * the chart (PLC-03 to PLC-08) are in MediaAndLibraries.kt, the real website (PLC-10) and its
 * screen are in RealWebsite.kt, and the two rows of this app alone are in MultiplatformRows.kt.
 */
@Composable
fun UnstructuredSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit, onOpenWebsite: () -> Unit) {
    SectionPage(title = "Content with no structure", tag = "PLC", onBack = onBack, onOpenSettings = onOpenSettings) {
        NativeViews()
        HorizontalDivider()
        // PLC-02, AndroidViewBinding and AndroidFragment, is not here: apps/android covers it.
        WebPage()
        HorizontalDivider()
        MapWithPins()
        HorizontalDivider()
        Video()
        HorizontalDivider()
        Camera()
        HorizontalDivider()
        Lottie()
        HorizontalDivider()
        Charts()
        HorizontalDivider()
        // PLC-09, a ComposeView in an XML layout, is not here: apps/android covers it.
        RealWebsite(onOpen = onOpenWebsite)
        HorizontalDivider()
        SwiftUiInsideCompose()
        HorizontalDivider()
        ComposeResources()
    }
}

@Composable
private fun NativeViews() {
    val names = nativeViewNames
    Element(
        id = "PLC-01",
        title = names.api,
        note = "Two views of the target's own toolkit in a Compose screen: a ${names.text}, and " +
            "${names.custom.replaceFirstChar { it.lowercase() }} that draws five circles itself. " +
            "A tap on the circles moves their colors along.",
    ) {
        Caption(text = names.text)
        NativeText(
            text = "A ${names.text}: text laid out and drawn by ${names.toolkit}, not by Compose.",
            color = MaterialTheme.colorScheme.onSurface,
            modifier = Modifier
                .fillMaxWidth()
                .testTag("PLC-01-text-view"),
        )
        Caption(text = names.custom)
        val colors = with(MaterialTheme.colorScheme) { listOf(primary, tertiary, secondary, error, outline) }
        NativeCircles(
            colors = colors,
            modifier = Modifier
                .fillMaxWidth()
                .height(64.dp)
                .testTag("PLC-01-custom-view"),
        )
    }
}

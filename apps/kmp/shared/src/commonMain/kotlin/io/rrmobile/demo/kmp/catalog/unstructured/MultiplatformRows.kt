package io.rrmobile.demo.kmp.catalog.unstructured

import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.TargetNotice
import io.rrmobile.demo.kmp.catalog.components.outlined
import io.rrmobile.demo.kmp.platform.Target
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.resources.Res
import io.rrmobile.demo.kmp.resources.plc_picture_png
import io.rrmobile.demo.kmp.resources.plc_picture_svg
import io.rrmobile.demo.kmp.resources.plc_picture_vector
import org.jetbrains.compose.resources.DrawableResource
import org.jetbrains.compose.resources.painterResource

// The two rows only this app has. Their IDs carry a K, so the numbers of the rows that
// apps/android has too stay the same in both catalogs.

@Composable
internal fun SwiftUiInsideCompose() {
    Element(
        id = "PLC-K01",
        title = "A SwiftUI view inside Compose",
        note = "A card made with SwiftUI by the iOS app around the shared code, which hands it over in " +
            "a view controller. Compose shows it with UIKitViewController. Only iOS has it.",
    ) {
        if (currentTarget == Target.Ios) {
            SwiftUiCard(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(176.dp)
                    .outlined()
                    .testTag("PLC-K01-swiftui"),
            )
        } else {
            TargetNotice(what = "SwiftUI", why = "is Apple's toolkit, and only the iOS app can make a view with it")
        }
    }
}

@Composable
internal fun ComposeResources() {
    Element(
        id = "PLC-K02",
        title = "Compose resources: vector XML, PNG, SVG",
        note = "The same small picture three times, from three kinds of file among the app's Compose " +
            "resources. The vector XML and the SVG are drawn from their shapes; the PNG is a bitmap. " +
            "Android cannot read an SVG resource.",
    ) {
        Row(horizontalArrangement = Arrangement.spacedBy(24.dp), verticalAlignment = Alignment.Bottom) {
            Picture(caption = "Vector XML", resource = Res.drawable.plc_picture_vector, tag = "PLC-K02-vector")
            Picture(caption = "PNG", resource = Res.drawable.plc_picture_png, tag = "PLC-K02-png")
            if (currentTarget != Target.Android) {
                Picture(caption = "SVG", resource = Res.drawable.plc_picture_svg, tag = "PLC-K02-svg")
            }
        }
        if (currentTarget == Target.Android) {
            TargetNotice(
                what = "An SVG resource",
                why = "is read with Skia, which Compose on Android does not use",
                modifier = Modifier.padding(top = 8.dp),
            )
        }
    }
}

@Composable
private fun Picture(caption: String, resource: DrawableResource, tag: String) {
    Column {
        Caption(text = caption)
        Image(
            painter = painterResource(resource),
            contentDescription = "A circle in a rounded square, from a $caption file",
            modifier = Modifier
                .size(48.dp)
                .testTag(tag),
        )
    }
}

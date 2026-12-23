package io.rrmobile.demo.kmp.home

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import io.rrmobile.demo.kmp.catalog.CatalogSections
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.sdk.Recording
import io.rrmobile.demo.kmp.ui.components.AppTopBar

/** The app's first screen: the shop and the catalog, the same Compose code on every target. */
@Composable
fun HomeScreen(
    onOpenShop: () -> Unit,
    onOpenCatalog: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    Scaffold(
        topBar = { AppTopBar(title = "rrmobile", onOpenSettings = onOpenSettings) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp)
                .testTag("HOME"),
        ) {
            Spacer(Modifier.height(8.dp))
            Text(
                text = "EXAMPLE APP",
                style = MaterialTheme.typography.labelLarge.copy(letterSpacing = 3.sp),
                color = MaterialTheme.colorScheme.tertiary,
            )
            Spacer(Modifier.height(8.dp))
            Text(
                text = "${currentTarget.label},\nCompose Multiplatform.",
                style = MaterialTheme.typography.displaySmall,
            )
            Spacer(Modifier.height(12.dp))
            Text(
                text = "Two ways to exercise the recorder: a realistic shop, and a catalog of every element. " +
                    "Written once in Kotlin, for Android, iOS, desktop and web.",
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )

            Spacer(Modifier.height(20.dp))
            HomeCard(
                kicker = "REALISTIC FLOW",
                title = "Shop",
                caption = "Clothes, shoes and accessories. Starts at login.",
                containerColor = MaterialTheme.colorScheme.primary,
                contentColor = MaterialTheme.colorScheme.onPrimary,
                tag = "HOME-shop",
                onClick = onOpenShop,
            )
            Spacer(Modifier.height(16.dp))
            val sections = CatalogSections.size
            val elements = CatalogSections.sumOf { it.elements }
            HomeCard(
                kicker = "$sections SECTIONS, $elements ELEMENTS",
                title = "Catalog",
                caption = "Every Compose element, one section at a time.",
                containerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                contentColor = MaterialTheme.colorScheme.onSurface,
                tag = "HOME-catalog",
                onClick = onOpenCatalog,
            )

            Spacer(Modifier.height(24.dp))
            Text(
                text = (
                    if (Recording.available) "This app records itself and sends the recording to the collector service. "
                    else "Nothing is recorded here yet: the Kotlin Multiplatform SDK does not record on this target. "
                    ) + "Everything uses fake data. Shop photos load from the network.",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
            Spacer(Modifier.height(32.dp))
        }
    }
}

@Composable
private fun HomeCard(
    kicker: String,
    title: String,
    caption: String,
    containerColor: Color,
    contentColor: Color,
    tag: String,
    onClick: () -> Unit,
) {
    Surface(
        onClick = onClick,
        modifier = Modifier
            .fillMaxWidth()
            .heightIn(min = 184.dp)
            .testTag(tag),
        shape = MaterialTheme.shapes.large,
        color = containerColor,
        contentColor = contentColor,
    ) {
        Column(
            modifier = Modifier.padding(24.dp),
            verticalArrangement = Arrangement.SpaceBetween,
        ) {
            Column {
                Text(
                    text = kicker,
                    style = MaterialTheme.typography.labelMedium.copy(letterSpacing = 2.sp),
                )
                Spacer(Modifier.height(8.dp))
                Text(text = title, style = MaterialTheme.typography.displaySmall)
                Spacer(Modifier.height(4.dp))
                Text(text = caption, style = MaterialTheme.typography.bodyMedium)
            }
            Spacer(Modifier.height(24.dp))
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(text = "Open", style = MaterialTheme.typography.labelLarge)
                Spacer(Modifier.width(4.dp))
                Icon(
                    painter = painterResource(Res.drawable.ic_chevron_right),
                    contentDescription = null,
                )
            }
        }
    }
}

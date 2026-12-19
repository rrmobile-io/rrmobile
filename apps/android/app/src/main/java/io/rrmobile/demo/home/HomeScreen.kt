package io.rrmobile.demo.home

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
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import android.content.Intent
import io.rrmobile.demo.R
import io.rrmobile.demo.catalog.CatalogSections
import io.rrmobile.demo.ui.components.AppTopBar
import io.rrmobile.demo.views.catalog.ViewsCatalogActivity
import io.rrmobile.demo.views.catalog.ViewsCatalogSections
import io.rrmobile.demo.views.shop.ViewsShopActivity

/**
 * The app's first screen. The shop and the catalog exist twice, built with Jetpack Compose and
 * built with Views; the switch at the top picks which of the two the cards open. The Views side
 * runs in activities of its own.
 */
@Composable
fun HomeScreen(
    onOpenShop: () -> Unit,
    onOpenCatalog: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    val context = LocalContext.current
    var views by rememberSaveable { mutableStateOf(false) }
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
                text = if (views) "Android,\nViews." else "Android,\nJetpack Compose.",
                style = MaterialTheme.typography.displaySmall,
            )
            Spacer(Modifier.height(12.dp))
            Text(
                text = "Two ways to exercise the recorder: a realistic shop, and a catalog of every element. " +
                    "Each is built twice, with Jetpack Compose and with Views.",
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )

            Spacer(Modifier.height(20.dp))
            SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth().testTag("HOME-toolkit")) {
                SegmentedButton(
                    selected = !views,
                    onClick = { views = false },
                    shape = SegmentedButtonDefaults.itemShape(index = 0, count = 2),
                    modifier = Modifier.testTag("HOME-toolkit-compose"),
                ) {
                    Text(text = "Compose")
                }
                SegmentedButton(
                    selected = views,
                    onClick = { views = true },
                    shape = SegmentedButtonDefaults.itemShape(index = 1, count = 2),
                    modifier = Modifier.testTag("HOME-toolkit-views"),
                ) {
                    Text(text = "Views")
                }
            }

            Spacer(Modifier.height(20.dp))
            HomeCard(
                kicker = "REALISTIC FLOW",
                title = "Shop",
                caption = "Clothes, shoes and accessories. Starts at login.",
                containerColor = MaterialTheme.colorScheme.primary,
                contentColor = MaterialTheme.colorScheme.onPrimary,
                tag = "HOME-shop",
                onClick = {
                    if (views) context.startActivity(Intent(context, ViewsShopActivity::class.java)) else onOpenShop()
                },
            )
            Spacer(Modifier.height(16.dp))
            val sections = if (views) ViewsCatalogSections.size else CatalogSections.size
            val elements = if (views) ViewsCatalogSections.sumOf { it.elements } else CatalogSections.sumOf { it.elements }
            HomeCard(
                kicker = "$sections SECTIONS, $elements ELEMENTS",
                title = "Catalog",
                caption = if (views) {
                    "Every widget of the framework, AppCompat and Material Components, one section at a time."
                } else {
                    "Every Compose element, one section at a time."
                },
                containerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                contentColor = MaterialTheme.colorScheme.onSurface,
                tag = "HOME-catalog",
                onClick = {
                    if (views) context.startActivity(Intent(context, ViewsCatalogActivity::class.java)) else onOpenCatalog()
                },
            )

            Spacer(Modifier.height(24.dp))
            Text(
                text = "The app records itself from the moment it starts. Everything uses fake data. " +
                    "Shop photos load from the network.",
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
                    painter = painterResource(R.drawable.ic_chevron_right),
                    contentDescription = null,
                )
            }
        }
    }
}

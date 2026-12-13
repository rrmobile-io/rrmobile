package com.example.rrmobile.compose.home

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
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.ui.components.AppTopBar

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
                text = "Android,\nJetpack Compose.",
                style = MaterialTheme.typography.displaySmall,
            )
            Spacer(Modifier.height(12.dp))
            Text(
                text = "Two ways to exercise the recorder: a realistic shop, and a catalog of every Compose element.",
                style = MaterialTheme.typography.bodyLarge,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )

            Spacer(Modifier.height(32.dp))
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
            HomeCard(
                kicker = "16 SECTIONS, 186 ELEMENTS",
                title = "Catalog",
                caption = "Every Compose element, one section at a time.",
                containerColor = MaterialTheme.colorScheme.surfaceContainerHigh,
                contentColor = MaterialTheme.colorScheme.onSurface,
                tag = "HOME-catalog",
                onClick = onOpenCatalog,
            )

            Spacer(Modifier.height(24.dp))
            Text(
                text = "Batch 5, and the SDK. The shop is complete. The catalog has 13 of its 16 sections: " +
                    "text, text input, buttons, selection controls, surfaces and containers, layout, " +
                    "lists and scrolling, navigation and app bars, overlays, progress and loading, " +
                    "images and graphics, animation, and SDK controls. The app records itself from " +
                    "the moment it starts. Everything uses fake data. Shop photos load from the network.",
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

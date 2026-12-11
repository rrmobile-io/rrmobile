package com.example.rrmobile.compose.catalog

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.ListItem
import androidx.compose.material3.ListItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.CodeChip
import com.example.rrmobile.compose.ui.components.AppTopBar

/** The list of catalog sections. Sections that are not built yet are shown but disabled. */
@Composable
fun CatalogScreen(
    onBack: () -> Unit,
    onOpenSection: (String) -> Unit,
    onOpenSettings: () -> Unit,
) {
    Scaffold(
        topBar = { AppTopBar(title = "Catalog", onOpenSettings = onOpenSettings, onBack = onBack) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .testTag("CATALOG"),
        ) {
            items(items = CatalogSections, key = { it.code }) { section ->
                val route = section.route
                val available = route != null
                ListItem(
                    headlineContent = { Text(text = section.title) },
                    supportingContent = { Text(text = "${section.elements} elements") },
                    leadingContent = { CodeChip(code = section.code) },
                    trailingContent = {
                        if (available) {
                            Icon(
                                painter = painterResource(R.drawable.ic_chevron_right),
                                contentDescription = null,
                            )
                        } else {
                            Text(text = "Batch ${section.batch}")
                        }
                    },
                    colors = ListItemDefaults.colors(containerColor = MaterialTheme.colorScheme.background),
                    modifier = Modifier
                        .clickable(enabled = available) {
                            if (route != null) onOpenSection(route)
                        }
                        .alpha(if (available) 1f else 0.5f)
                        .testTag("CATALOG-${section.code}"),
                )
                HorizontalDivider()
            }
        }
    }
}

package com.example.rrmobile.compose.catalog.components

import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.ui.components.AppTopBar

/**
 * The frame of one catalog section: the top bar and one scrolling column of elements.
 * The column moves up with the keyboard, so a focused field is never hidden behind it.
 *
 * @param tag the section code, such as "INP"; it is the column's test tag
 */
@Composable
fun SectionPage(
    title: String,
    tag: String,
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
    content: @Composable ColumnScope.() -> Unit,
) {
    Scaffold(
        topBar = { AppTopBar(title = title, onOpenSettings = onOpenSettings, onBack = onBack) },
        containerColor = MaterialTheme.colorScheme.background,
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .consumeWindowInsets(padding)
                .imePadding()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp)
                .testTag(tag),
        ) {
            content()
            Spacer(Modifier.height(32.dp))
        }
    }
}

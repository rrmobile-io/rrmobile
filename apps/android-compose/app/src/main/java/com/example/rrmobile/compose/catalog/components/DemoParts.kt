package com.example.rrmobile.compose.catalog.components

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.ui.components.AppTopBar

/** The outline every framed demo shares. */
val DemoFrameShape = RoundedCornerShape(16.dp)

/**
 * A box of a fixed height with an outline, for a demo that needs room of its own: a list, a whole
 * screen frame, a drawer. It is as wide as the page and clips what it holds.
 */
@Composable
fun DemoFrame(
    height: Dp,
    modifier: Modifier = Modifier,
    contentAlignment: Alignment = Alignment.TopStart,
    content: @Composable BoxScope.() -> Unit,
) {
    Box(
        modifier = modifier
            .fillMaxWidth()
            .height(height)
            .clip(DemoFrameShape)
            .border(width = 1.dp, color = MaterialTheme.colorScheme.outlineVariant, shape = DemoFrameShape)
            .background(MaterialTheme.colorScheme.surface),
        contentAlignment = contentAlignment,
        content = content,
    )
}

/** A thin outline around a sample, so the space it takes is visible. */
@Composable
fun Modifier.outlined(): Modifier =
    border(width = 1.dp, color = MaterialTheme.colorScheme.outlineVariant, shape = MaterialTheme.shapes.small)

/**
 * A colored block with a short label: the thing most layout and scrolling demos arrange.
 *
 * @param tone picks one of four colors, so neighbors are easy to tell apart
 */
@Composable
fun Block(
    label: String,
    modifier: Modifier = Modifier,
    tone: Int = 0,
) {
    val scheme = MaterialTheme.colorScheme
    val (color, onColor) = when (tone.mod(4)) {
        0 -> scheme.primaryContainer to scheme.onPrimaryContainer
        1 -> scheme.tertiaryContainer to scheme.onTertiaryContainer
        2 -> scheme.secondary to scheme.onSecondary
        else -> scheme.inverseSurface to scheme.inverseOnSurface
    }
    Box(
        modifier = modifier
            .background(color = color, shape = MaterialTheme.shapes.small)
            .padding(horizontal = 8.dp, vertical = 4.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = label,
            color = onColor,
            style = MaterialTheme.typography.labelMedium,
            textAlign = TextAlign.Center,
        )
    }
}

/**
 * A row of chips where one is chosen: the switch most demos use to change a variant.
 *
 * @param tag each chip's test tag is this, a dash, and the option in lowercase
 */
@Composable
fun ChoiceChips(
    options: List<String>,
    selected: Int,
    onSelect: (Int) -> Unit,
    tag: String,
    modifier: Modifier = Modifier,
) {
    FlowRow(modifier = modifier, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        options.forEachIndexed { index, option ->
            FilterChip(
                selected = index == selected,
                onClick = { onSelect(index) },
                label = { Text(text = option) },
                modifier = Modifier.testTag("$tag-${option.lowercase().replace(' ', '-')}"),
            )
        }
    }
}

/** The button of a row whose demo needs the whole window: it opens the demo's own screen. */
@Composable
fun OpenDemoButton(
    text: String,
    tag: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    FilledTonalButton(onClick = onClick, modifier = modifier.testTag(tag)) {
        Text(text = text)
        Spacer(Modifier.width(8.dp))
        Icon(
            painter = painterResource(R.drawable.ic_arrow_forward),
            contentDescription = null,
            modifier = Modifier.size(18.dp),
        )
    }
}

/**
 * The frame of a demo that has a screen of its own: the app's top bar and the demo below it.
 * Demos that show a top bar of their own do not use it.
 */
@Composable
fun DemoScreen(
    title: String,
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
    content: @Composable (PaddingValues) -> Unit,
) {
    Scaffold(
        topBar = { AppTopBar(title = title, onOpenSettings = onOpenSettings, onBack = onBack) },
        containerColor = MaterialTheme.colorScheme.background,
        content = content,
    )
}

/** A row of a demo list: a colored square and one line of text. */
@Composable
fun DemoRow(text: String, modifier: Modifier = Modifier, tone: Int = 0) {
    Row(
        modifier = modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Block(label = "", tone = tone, modifier = Modifier.size(28.dp))
        Spacer(Modifier.width(16.dp))
        Text(text = text, style = MaterialTheme.typography.bodyLarge)
    }
}

/** A plain list of numbered rows, for demos where the list only has to be there and scroll. */
@Composable
fun DemoList(
    modifier: Modifier = Modifier,
    count: Int = 30,
    state: LazyListState = rememberLazyListState(),
    contentPadding: PaddingValues = PaddingValues(0.dp),
) {
    LazyColumn(modifier = modifier, state = state, contentPadding = contentPadding) {
        items(count = count, key = { it }) { index ->
            DemoRow(text = "Row ${index + 1}", tone = index)
        }
    }
}

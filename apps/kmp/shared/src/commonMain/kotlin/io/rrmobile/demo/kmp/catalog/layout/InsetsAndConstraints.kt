package io.rrmobile.demo.kmp.catalog.layout

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.displayCutoutPadding
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.ime
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeContentPadding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.foundation.layout.systemGestures
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.input.rememberTextFieldState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.ChoiceChips
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.OpenDemoButton
import io.rrmobile.demo.kmp.catalog.components.outlined
import kotlin.math.roundToInt

@Composable
internal fun WindowInsetsRow(onOpenInsets: () -> Unit) {
    Element(
        id = "LAY-13",
        title = "Window insets",
        note = "The app draws edge to edge, behind the status bar and the navigation bar. The screen below " +
            "takes the whole window and shows what each inset padding keeps clear.",
    ) {
        OpenDemoButton(text = "Open the window insets screen", tag = "LAY-13-open", onClick = onOpenInsets)
    }
}

/** The inset paddings of LAY-13, in the order of the chips. */
private val InsetChoices = listOf(
    "None",
    "statusBarsPadding",
    "navigationBarsPadding",
    "systemBarsPadding",
    "displayCutoutPadding",
    "imePadding",
    "safeDrawingPadding",
    "safeContentPadding",
    "windowInsetsPadding",
)

/**
 * LAY-13 on a screen of its own. The tinted area is the whole window, edge to edge; the outlined
 * area is the content after the chosen inset padding. With "None" the two are the same.
 */
@Composable
fun WindowInsetsScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    var choice by rememberSaveable { mutableIntStateOf(InsetChoices.indexOf("safeDrawingPadding")) }
    val insetPadding = when (InsetChoices[choice]) {
        "statusBarsPadding" -> Modifier.statusBarsPadding()
        "navigationBarsPadding" -> Modifier.navigationBarsPadding()
        "systemBarsPadding" -> Modifier.systemBarsPadding()
        "displayCutoutPadding" -> Modifier.displayCutoutPadding()
        "imePadding" -> Modifier.imePadding()
        "safeDrawingPadding" -> Modifier.safeDrawingPadding()
        "safeContentPadding" -> Modifier.safeContentPadding()
        // The general form: any set of insets. Here, the edges the system keeps for its gestures.
        "windowInsetsPadding" -> Modifier.windowInsetsPadding(WindowInsets.systemGestures)
        else -> Modifier
    }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(MaterialTheme.colorScheme.tertiaryContainer)
            .testTag("LAY-13-window"),
    ) {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .then(insetPadding)
                .background(MaterialTheme.colorScheme.background)
                .border(width = 2.dp, color = MaterialTheme.colorScheme.tertiary)
                .testTag("LAY-13-content"),
        ) {
            EdgeLabel(text = "Top edge of the content", alignment = Alignment.TopCenter)
            EdgeLabel(text = "Bottom edge of the content", alignment = Alignment.BottomCenter)

            Column(
                modifier = Modifier
                    .align(Alignment.Center)
                    .padding(vertical = 28.dp)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 24.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Text(text = "Window insets", style = MaterialTheme.typography.titleLarge)
                Text(
                    text = "The tinted area is the window. The outlined area is the content after the padding " +
                        "chosen below. Type in the field to bring up the keyboard.",
                    style = MaterialTheme.typography.bodyMedium,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                OutlinedTextField(
                    state = rememberTextFieldState(),
                    label = { Text(text = "Tap to open the keyboard") },
                    modifier = Modifier.fillMaxWidth().testTag("LAY-13-field"),
                )
                ChoiceChips(
                    options = InsetChoices,
                    selected = choice,
                    onSelect = { choice = it },
                    tag = "LAY-13-choice",
                )
                InsetSizes()
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    Button(onClick = onBack, modifier = Modifier.testTag("LAY-13-back")) {
                        Text(text = "Back")
                    }
                    OutlinedButton(onClick = onOpenSettings, modifier = Modifier.testTag("LAY-13-settings")) {
                        Text(text = "Settings")
                    }
                }
            }
        }
    }
}

@Composable
private fun BoxScope.EdgeLabel(text: String, alignment: Alignment) {
    Text(
        text = text,
        modifier = Modifier.align(alignment).padding(4.dp),
        style = MaterialTheme.typography.labelSmall,
        color = MaterialTheme.colorScheme.tertiary,
    )
}

/** The size of each inset right now, in dp. It changes when the keyboard opens or the phone turns. */
@Composable
private fun InsetSizes() {
    val density = LocalDensity.current
    val direction = LocalLayoutDirection.current
    val sizes = listOf(
        "Status bar, top" to WindowInsets.statusBars.getTop(density),
        "Navigation bar, bottom" to WindowInsets.navigationBars.getBottom(density),
        "Display cutout, top" to WindowInsets.displayCutout.getTop(density),
        "Keyboard, bottom" to WindowInsets.ime.getBottom(density),
        "System gestures, left" to WindowInsets.systemGestures.getLeft(density, direction),
        "System gestures, right" to WindowInsets.systemGestures.getRight(density, direction),
        "System gestures, bottom" to WindowInsets.systemGestures.getBottom(density),
    )
    Column(modifier = Modifier.fillMaxWidth().outlined().padding(12.dp).testTag("LAY-13-sizes")) {
        sizes.forEach { (name, pixels) ->
            Row(modifier = Modifier.fillMaxWidth()) {
                Text(text = name, style = MaterialTheme.typography.bodySmall, modifier = Modifier.weight(1f))
                Text(
                    text = "${with(density) { pixels.toDp() }.value.roundToInt()} dp",
                    style = MaterialTheme.typography.bodySmall.copy(fontFamily = FontFamily.Monospace),
                )
            }
        }
    }
}

@Composable
internal fun ConstraintScreen() {
    Element(
        id = "LAY-15",
        title = "ConstraintLayout",
        note = "One screen placed with constraints: a barrier after the two labels, a guideline at half the " +
            "width and a chain of three buttons. The payment step of the shop's checkout has the same " +
            "kind of layout, made of rows and columns so that every target has it.",
    ) {
        ConstraintSample()
    }
}

/**
 * The screen of LAY-15. ConstraintLayout for Compose is an Android library, so only Android
 * draws it; the other targets show a notice in its place.
 */
@Composable
internal expect fun ConstraintSample()

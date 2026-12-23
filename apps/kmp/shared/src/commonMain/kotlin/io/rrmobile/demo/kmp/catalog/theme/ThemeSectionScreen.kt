package io.rrmobile.demo.kmp.catalog.theme

import io.rrmobile.demo.kmp.resources.*
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Button
import androidx.compose.material3.Checkbox
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.ListItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Slider
import androidx.compose.material3.Switch
import androidx.compose.material3.rememberSliderState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.luminance
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import org.jetbrains.compose.resources.painterResource
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.ChoiceChips
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.catalog.components.SectionPage
import io.rrmobile.demo.kmp.platform.currentTarget
import io.rrmobile.demo.kmp.platform.dynamicColorAvailable
import io.rrmobile.demo.kmp.platform.fixed
import io.rrmobile.demo.kmp.settings.LocalAppSettings
import io.rrmobile.demo.kmp.settings.ThemeMode

/**
 * Catalog section THM: theme and conditions. Rows THM-01 to THM-07.
 *
 * These are not elements: they change how every element renders. The theme, color, font scale and
 * direction switches (THM-01 to THM-04) are the same settings as in the settings sheet, so a change
 * here reaches every screen of the app. Each row also shows a few samples, so the change can be
 * seen without leaving the page.
 *
 * The window, the lifecycle and the accessibility services (THM-05 to THM-07) are conditions the
 * system sets. Their rows, in Conditions.kt, show what the app sees of them.
 */
@Composable
fun ThemeSectionScreen(onBack: () -> Unit, onOpenSettings: () -> Unit) {
    SectionPage(title = "Theme and conditions", tag = "THM", onBack = onBack, onOpenSettings = onOpenSettings) {
        ThemeKind()
        HorizontalDivider()
        Colors()
        HorizontalDivider()
        FontScale()
        HorizontalDivider()
        Direction()
        HorizontalDivider()
        WindowSize()
        HorizontalDivider()
        AppLifecycle()
        HorizontalDivider()
        AccessibilityServices()
    }
}

/** A line that says what a row sees now. */
@Composable
internal fun Readout(text: String, tag: String, modifier: Modifier = Modifier) {
    Text(
        text = text,
        modifier = modifier
            .padding(top = 8.dp)
            .testTag(tag),
        style = MaterialTheme.typography.bodySmall,
        color = MaterialTheme.colorScheme.onSurfaceVariant,
    )
}

/** A label and a switch on one line. */
@Composable
internal fun SwitchLine(label: String, checked: Boolean, onCheckedChange: (Boolean) -> Unit, tag: String, enabled: Boolean = true) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(text = label, modifier = Modifier.weight(1f), style = MaterialTheme.typography.bodyLarge)
        Switch(checked = checked, onCheckedChange = onCheckedChange, enabled = enabled, modifier = Modifier.testTag(tag))
    }
}

@Composable
private fun ThemeKind() {
    Element(
        id = "THM-01",
        title = "MaterialTheme and MaterialExpressiveTheme",
        note = "The expressive theme brings its own motion, springier than the standard one, and its own " +
            "light colors. Press the samples to see the motion; the colors change at once.",
    ) {
        val state = LocalAppSettings.current
        val settings = state.settings
        SwitchLine(
            label = "Expressive theme",
            checked = settings.expressiveTheme,
            onCheckedChange = { state.settings = settings.copy(expressiveTheme = it) },
            tag = "THM-01-switch",
        )
        Readout(
            text = "In use: " + if (settings.expressiveTheme) "MaterialExpressiveTheme" else "MaterialTheme",
            tag = "THM-01-in-use",
        )
        var checked by rememberSaveable { mutableStateOf(true) }
        val level = rememberSliderState(value = 0.6f)
        FlowRow(
            modifier = Modifier.padding(top = 8.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalArrangement = Arrangement.Center,
        ) {
            Button(onClick = {}) { Text(text = "Button") }
            OutlinedButton(onClick = {}) { Text(text = "Outlined") }
            Checkbox(checked = checked, onCheckedChange = { checked = it })
            Switch(checked = checked, onCheckedChange = { checked = it })
        }
        Slider(state = level, onValueChange = { level.value = it }, modifier = Modifier.testTag("THM-01-slider"))
    }
}

@Composable
private fun Colors() {
    Element(
        id = "THM-02",
        title = "Light, dark and dynamic color",
        note = "Every color of the app changes at once. Dynamic color takes the colors from the " +
            "wallpaper and needs Android 12 or newer.",
    ) {
        val state = LocalAppSettings.current
        val settings = state.settings
        val modes = ThemeMode.entries
        SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
            modes.forEachIndexed { index, mode ->
                SegmentedButton(
                    selected = settings.themeMode == mode,
                    onClick = { state.settings = settings.copy(themeMode = mode) },
                    shape = SegmentedButtonDefaults.itemShape(index = index, count = modes.size),
                    modifier = Modifier.testTag("THM-02-mode-${mode.label.lowercase()}"),
                ) {
                    Text(text = mode.label)
                }
            }
        }
        SwitchLine(
            label = "Dynamic color",
            checked = settings.dynamicColor,
            onCheckedChange = { state.settings = settings.copy(dynamicColor = it) },
            tag = "THM-02-wallpaper",
            enabled = dynamicColorAvailable,
        )
        if (!dynamicColorAvailable) {
            // Only Android 12 and newer take colors from the wallpaper; the switch stays, turned off.
            Caption(text = "No dynamic color on ${currentTarget.label}: the switch is off and the app's own colors are used")
        }
        val dark = MaterialTheme.colorScheme.background.luminance() < 0.5f
        Readout(
            text = "Now: ${if (dark) "dark" else "light"}; the phone is ${if (isSystemInDarkTheme()) "dark" else "light"}",
            tag = "THM-02-now",
        )
        Caption(text = "Some colors of the scheme in use")
        Swatches(MaterialTheme.colorScheme)
    }
}

@Composable
private fun Swatches(scheme: ColorScheme) {
    val swatches = listOf(
        "primary" to scheme.primary,
        "secondary" to scheme.secondary,
        "tertiary" to scheme.tertiary,
        "error" to scheme.error,
        "surface" to scheme.surface,
        "container" to scheme.surfaceContainerHigh,
        "outline" to scheme.outline,
        "on surface" to scheme.onSurface,
    )
    FlowRow(
        horizontalArrangement = Arrangement.spacedBy(8.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp),
        maxItemsInEachRow = 4,
        modifier = Modifier.testTag("THM-02-swatches"),
    ) {
        swatches.forEach { (name, color) ->
            Column(modifier = Modifier.weight(1f)) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(40.dp)
                        .background(color, MaterialTheme.shapes.small)
                        .border(1.dp, MaterialTheme.colorScheme.outlineVariant, MaterialTheme.shapes.small),
                )
                Text(text = name, style = MaterialTheme.typography.labelSmall)
                Text(
                    text = "#" + (color.toArgb() and 0xFFFFFF).toString(16).uppercase().padStart(6, '0'),
                    style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
        }
    }
}

private val Scales = listOf(0.85f, 1f, 1.3f, 2f)

@Composable
private fun FontScale() {
    Element(
        id = "THM-03",
        title = "Font scale",
        note = "The app's own font scale, which multiplies the phone's. Text grows, and the layouts " +
            "around it grow with it.",
    ) {
        val state = LocalAppSettings.current
        val settings = state.settings
        val labels = Scales.map { it.fixed(2).trimEnd('0').trimEnd('.') + "x" }
        ChoiceChips(
            options = labels,
            selected = Scales.indexOfFirst { kotlin.math.abs(it - settings.fontScale) < 0.01f },
            onSelect = { state.settings = settings.copy(fontScale = Scales[it]) },
            tag = "THM-03-scale",
        )
        // The app multiplies the device's scale by its own setting (AppSettings.kt), so the
        // device's is what is drawn, divided by the app's.
        val drawn = LocalDensity.current.fontScale
        val phone = drawn / settings.fontScale
        Readout(
            text = "The phone's scale ${format(phone)} times the app's ${format(settings.fontScale)}: text is drawn at ${format(drawn)}",
            tag = "THM-03-now",
        )
        Caption(text = "Samples")
        Text(text = "Headline", style = MaterialTheme.typography.headlineSmall)
        Text(text = "A title", style = MaterialTheme.typography.titleMedium)
        Text(
            text = "A paragraph of body text that wraps onto a second line when the text grows.",
            style = MaterialTheme.typography.bodyMedium,
        )
        Button(onClick = {}, modifier = Modifier.padding(top = 8.dp)) { Text(text = "A button") }
    }
}

private fun format(value: Float): String = value.fixed(2)

@Composable
private fun Direction() {
    Element(
        id = "THM-04",
        title = "Layout direction",
        note = "Right to left mirrors the layout: rows start on the right and arrows point the other " +
            "way. Only the direction changes; the text stays English.",
    ) {
        val state = LocalAppSettings.current
        val settings = state.settings
        SwitchLine(
            label = "Right-to-left layout",
            checked = settings.rightToLeft,
            onCheckedChange = { state.settings = settings.copy(rightToLeft = it) },
            tag = "THM-04-switch",
        )
        val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
        Readout(text = "Layout direction: " + if (rtl) "right to left" else "left to right", tag = "THM-04-now")
        Caption(text = "Samples")
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            listOf("1", "2", "3").forEachIndexed { index, label ->
                Box(
                    modifier = Modifier
                        .size(40.dp)
                        .background(
                            if (index == 0) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceVariant,
                            MaterialTheme.shapes.small,
                        ),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        text = label,
                        color = if (index == 0) MaterialTheme.colorScheme.onPrimary else MaterialTheme.colorScheme.onSurfaceVariant,
                    )
                }
            }
        }
        LinearProgressIndicator(
            progress = { 0.3f },
            modifier = Modifier
                .padding(vertical = 12.dp)
                .fillMaxWidth(),
        )
        ListItem(
            supportingContent = { Text(text = "The arrow points to where the row leads") },
            leadingContent = { Icon(painter = painterResource(Res.drawable.ic_history), contentDescription = null) },
            trailingContent = { Icon(painter = painterResource(Res.drawable.ic_arrow_forward), contentDescription = null) },
            modifier = Modifier
                .fillMaxWidth()
                .border(1.dp, MaterialTheme.colorScheme.outlineVariant, MaterialTheme.shapes.small),
        ) { Text(text = "Next step") }
    }
}

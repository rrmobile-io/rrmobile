package com.example.rrmobile.compose.settings

import android.os.Build
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SheetValue
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.rememberBottomSheetState
import androidx.compose.material3.rememberSliderState
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.catalog.sdk.RecordingControls
import com.example.rrmobile.compose.sdk.Recording
import java.util.Locale

/**
 * Settings and SDK panel, reachable from every screen.
 * The SDK panel holds the controls a tester wants on any screen: the state of the recording,
 * the buttons of SDK-01, and a custom event. The rest is in the catalog's SDK section.
 */
@Composable
fun SettingsSheet(onDismiss: () -> Unit, onOpenSdkControls: () -> Unit) {
    val state = LocalAppSettings.current
    val settings = state.settings
    // Opens straight to full height: the partially expanded stop is left out.
    val sheetState = rememberBottomSheetState(
        initialValue = SheetValue.Hidden,
        enabledValues = setOf(SheetValue.Hidden, SheetValue.Expanded),
    )

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp)
                .navigationBarsPadding()
                .testTag("SETTINGS"),
        ) {
            Text(text = "Settings", style = MaterialTheme.typography.headlineSmall)
            Spacer(Modifier.height(20.dp))

            Text(text = "Theme", style = MaterialTheme.typography.titleSmall)
            Spacer(Modifier.height(8.dp))
            SingleChoiceSegmentedButtonRow(modifier = Modifier.fillMaxWidth()) {
                val modes = ThemeMode.entries
                modes.forEachIndexed { index, mode ->
                    SegmentedButton(
                        selected = settings.themeMode == mode,
                        onClick = { state.settings = settings.copy(themeMode = mode) },
                        shape = SegmentedButtonDefaults.itemShape(index = index, count = modes.size),
                    ) {
                        Text(text = mode.label)
                    }
                }
            }

            Spacer(Modifier.height(8.dp))
            SettingSwitch(
                label = "Expressive theme",
                caption = "MaterialExpressiveTheme: expressive motion, and its own light colors.",
                checked = settings.expressiveTheme,
                enabled = true,
                tag = "THM-01-expressive",
                onCheckedChange = { state.settings = settings.copy(expressiveTheme = it) },
            )
            SettingSwitch(
                label = "Dynamic color",
                caption = "Colors from the wallpaper. Needs Android 12 or newer.",
                checked = settings.dynamicColor,
                enabled = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S,
                tag = "THM-02-dynamic",
                onCheckedChange = { state.settings = settings.copy(dynamicColor = it) },
            )
            SettingSwitch(
                label = "Right-to-left layout",
                caption = "Mirrors every screen.",
                checked = settings.rightToLeft,
                enabled = true,
                tag = "THM-04-rtl",
                onCheckedChange = { state.settings = settings.copy(rightToLeft = it) },
            )

            Spacer(Modifier.height(8.dp))
            Text(
                text = "Font scale: " + String.format(Locale.US, "%.2f", settings.fontScale) + "x",
                style = MaterialTheme.typography.titleSmall,
            )
            val fontScaleSlider = rememberSliderState(value = settings.fontScale, trackRange = 0.85f..2f)
            Slider(
                state = fontScaleSlider,
                onValueChange = {
                    fontScaleSlider.value = it
                    state.settings = state.settings.copy(fontScale = it)
                },
                modifier = Modifier.testTag("THM-03-font-scale"),
            )

            Spacer(Modifier.height(8.dp))
            HorizontalDivider()
            Spacer(Modifier.height(20.dp))

            Text(text = "SDK panel", style = MaterialTheme.typography.headlineSmall)
            Spacer(Modifier.height(12.dp))
            Surface(
                shape = MaterialTheme.shapes.medium,
                color = MaterialTheme.colorScheme.surfaceContainerHigh,
                modifier = Modifier.fillMaxWidth(),
            ) {
                RecordingControls(modifier = Modifier.padding(16.dp))
            }
            Spacer(Modifier.height(12.dp))
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                OutlinedButton(
                    onClick = { Recording.sendDemoEvent() },
                    modifier = Modifier
                        .weight(1f)
                        .testTag("SDK-04-custom-event"),
                ) {
                    Text(text = "Custom event")
                }
                OutlinedButton(
                    onClick = onOpenSdkControls,
                    modifier = Modifier
                        .weight(1f)
                        .testTag("SETTINGS-sdk-controls"),
                ) {
                    Text(text = "All SDK controls")
                }
            }
            Spacer(Modifier.height(24.dp))
        }
    }
}

@Composable
private fun SettingSwitch(
    label: String,
    caption: String,
    checked: Boolean,
    enabled: Boolean,
    tag: String,
    onCheckedChange: (Boolean) -> Unit,
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(text = label, style = MaterialTheme.typography.bodyLarge)
            Text(
                text = caption,
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        }
        Switch(
            checked = checked,
            onCheckedChange = onCheckedChange,
            enabled = enabled,
            modifier = Modifier.testTag(tag),
        )
    }
}

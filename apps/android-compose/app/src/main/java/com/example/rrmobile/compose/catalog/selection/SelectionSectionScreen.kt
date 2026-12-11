package com.example.rrmobile.compose.catalog.selection

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.selection.triStateToggleable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.systemGestureExclusion
import androidx.compose.material3.AssistChip
import androidx.compose.material3.AssistChipDefaults
import androidx.compose.material3.Checkbox
import androidx.compose.material3.ElevatedAssistChip
import androidx.compose.material3.ElevatedFilterChip
import androidx.compose.material3.ElevatedSuggestionChip
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.InputChip
import androidx.compose.material3.InputChipDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.RadioButton
import androidx.compose.material3.RangeSlider
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.SuggestionChip
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TriStateCheckbox
import androidx.compose.material3.VerticalSlider
import androidx.compose.material3.rememberRangeSliderState
import androidx.compose.material3.rememberSliderState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.toMutableStateList
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.unit.dp
import com.example.rrmobile.compose.R
import com.example.rrmobile.compose.catalog.components.Caption
import com.example.rrmobile.compose.catalog.components.Element
import com.example.rrmobile.compose.catalog.components.SectionPage
import kotlin.math.roundToInt

/** Catalog section SEL: checkboxes, radio buttons, switches, sliders and chips. Rows SEL-01 to SEL-10. */
@Composable
fun SelectionSectionScreen(
    onBack: () -> Unit,
    onOpenSettings: () -> Unit,
) {
    SectionPage(title = "Selection controls", tag = "SEL", onBack = onBack, onOpenSettings = onOpenSettings) {
        Checkboxes()
        HorizontalDivider()
        RadioButtons()
        HorizontalDivider()
        Switches()
        HorizontalDivider()
        Sliders()
        HorizontalDivider()
        RangeSliders()
        HorizontalDivider()
        VerticalSliders()
        HorizontalDivider()
        AssistChips()
        HorizontalDivider()
        FilterChips()
        HorizontalDivider()
        InputChips()
        HorizontalDivider()
        SuggestionChips()
    }
}

@Composable
private fun Checkboxes() {
    Element(id = "SEL-01", title = "Checkbox, TriStateCheckbox") {
        var first by rememberSaveable { mutableStateOf(true) }
        var second by rememberSaveable { mutableStateOf(false) }
        Caption(text = "Checked and unchecked. A checkbox alone has no text, only a state")
        Row {
            Checkbox(
                checked = first,
                onCheckedChange = { first = it },
                modifier = Modifier
                    .testTag("SEL-01-first")
                    .semantics { contentDescription = "First checkbox" },
            )
            Checkbox(
                checked = second,
                onCheckedChange = { second = it },
                modifier = Modifier
                    .testTag("SEL-01-second")
                    .semantics { contentDescription = "Second checkbox" },
            )
        }

        Caption(text = "Disabled: checked, unchecked, indeterminate")
        Row {
            Checkbox(checked = true, onCheckedChange = null, enabled = false, modifier = Modifier.padding(12.dp))
            Checkbox(checked = false, onCheckedChange = null, enabled = false, modifier = Modifier.padding(12.dp))
            TriStateCheckbox(
                state = ToggleableState.Indeterminate,
                onClick = null,
                enabled = false,
                modifier = Modifier.padding(12.dp),
            )
        }

        var email by rememberSaveable { mutableStateOf(true) }
        var texts by rememberSaveable { mutableStateOf(false) }
        val parent = when {
            email && texts -> ToggleableState.On
            !email && !texts -> ToggleableState.Off
            else -> ToggleableState.Indeterminate
        }
        Caption(text = "TriStateCheckbox: a parent that follows two children")
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .triStateToggleable(
                    state = parent,
                    role = Role.Checkbox,
                    onClick = {
                        val turnOn = parent != ToggleableState.On
                        email = turnOn
                        texts = turnOn
                    },
                )
                .padding(vertical = 12.dp)
                .testTag("SEL-01-parent"),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            TriStateCheckbox(state = parent, onClick = null)
            Spacer(Modifier.width(16.dp))
            Text(text = "All order updates")
        }
        LabeledCheckbox(label = "By email", checked = email, onChange = { email = it }, tag = "SEL-01-email")
        LabeledCheckbox(label = "By text message", checked = texts, onChange = { texts = it }, tag = "SEL-01-texts")
    }
}

/** The whole row toggles, so the label is part of the tap target. */
@Composable
private fun LabeledCheckbox(label: String, checked: Boolean, onChange: (Boolean) -> Unit, tag: String) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .toggleable(value = checked, role = Role.Checkbox, onValueChange = onChange)
            .padding(start = 32.dp, top = 12.dp, bottom = 12.dp)
            .testTag(tag),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Checkbox(checked = checked, onCheckedChange = null)
        Spacer(Modifier.width(16.dp))
        Text(text = label)
    }
}

@Composable
private fun RadioButtons() {
    Element(id = "SEL-02", title = "RadioButton") {
        val options = listOf("Standard delivery", "Express delivery", "Pick up in store")
        var selected by rememberSaveable { mutableIntStateOf(0) }
        Caption(text = "A group: one of three")
        Column(modifier = Modifier.selectableGroup()) {
            options.forEachIndexed { index, option ->
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .selectable(selected = selected == index, role = Role.RadioButton, onClick = { selected = index })
                        .padding(vertical = 12.dp)
                        .testTag("SEL-02-option-$index"),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    RadioButton(selected = selected == index, onClick = null)
                    Spacer(Modifier.width(16.dp))
                    Text(text = option)
                }
            }
        }
        Caption(text = "Selected: ${options[selected]}")

        Caption(text = "Disabled: selected and unselected")
        Row {
            RadioButton(selected = true, onClick = null, enabled = false, modifier = Modifier.padding(12.dp))
            RadioButton(selected = false, onClick = null, enabled = false, modifier = Modifier.padding(12.dp))
        }
    }
}

@Composable
private fun Switches() {
    Element(id = "SEL-03", title = "Switch") {
        var plain by rememberSaveable { mutableStateOf(true) }
        var second by rememberSaveable { mutableStateOf(false) }
        Caption(text = "On and off")
        Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
            Switch(
                checked = plain,
                onCheckedChange = { plain = it },
                modifier = Modifier
                    .testTag("SEL-03-first")
                    .semantics { contentDescription = "First switch" },
            )
            Switch(
                checked = second,
                onCheckedChange = { second = it },
                modifier = Modifier
                    .testTag("SEL-03-second")
                    .semantics { contentDescription = "Second switch" },
            )
        }

        var withIcon by rememberSaveable { mutableStateOf(true) }
        Caption(text = "With an icon in the thumb")
        Switch(
            checked = withIcon,
            onCheckedChange = { withIcon = it },
            modifier = Modifier
                .testTag("SEL-03-icon")
                .semantics { contentDescription = "Switch with an icon" },
            thumbContent = {
                Icon(
                    painter = painterResource(if (withIcon) R.drawable.ic_check else R.drawable.ic_close),
                    contentDescription = null,
                    modifier = Modifier.size(SwitchDefaults.IconSize),
                )
            },
        )

        Caption(text = "Disabled: on and off")
        Row(horizontalArrangement = Arrangement.spacedBy(16.dp)) {
            Switch(checked = true, onCheckedChange = null, enabled = false)
            Switch(checked = false, onCheckedChange = null, enabled = false)
        }
    }
}

/**
 * Sliders start close to the screen edge, where a sideways drag would begin the system
 * back gesture. Every slider on this screen opts out of that gesture.
 */
private fun Modifier.slider(tag: String): Modifier = this
    .systemGestureExclusion()
    .testTag(tag)

@Composable
private fun Sliders() {
    Element(id = "SEL-04", title = "Slider") {
        val continuous = rememberSliderState(value = 0.4f)
        Caption(text = "Continuous: ${(continuous.value * 100).roundToInt()}%")
        Slider(
            state = continuous,
            onValueChange = { continuous.value = it },
            modifier = Modifier.slider("SEL-04-continuous"),
        )

        val stepped = rememberSliderState(value = 40f, steps = 9, trackRange = 0f..100f)
        Caption(text = "Stepped, in tens: ${stepped.value.roundToInt()}")
        Slider(
            state = stepped,
            onValueChange = { stepped.value = it },
            modifier = Modifier.slider("SEL-04-stepped"),
        )

        val custom = rememberSliderState(value = 3f, steps = 3, trackRange = 1f..5f)
        val customSource = remember { MutableInteractionSource() }
        val customColors = SliderDefaults.colors(
            activeTrackColor = MaterialTheme.colorScheme.tertiary,
            inactiveTrackColor = MaterialTheme.colorScheme.tertiaryContainer,
        )
        Caption(text = "Custom thumb and track: ${custom.value.roundToInt()} of 5 stars")
        Slider(
            state = custom,
            onValueChange = { custom.value = it },
            modifier = Modifier.slider("SEL-04-custom"),
            interactionSource = customSource,
            thumb = {
                Icon(
                    painter = painterResource(R.drawable.ic_star),
                    contentDescription = null,
                    modifier = Modifier.size(32.dp),
                    tint = MaterialTheme.colorScheme.tertiary,
                )
            },
            track = { state ->
                SliderDefaults.Track(
                    sliderState = state,
                    modifier = Modifier.height(8.dp),
                    colors = customColors,
                    drawStopIndicator = null,
                )
            },
        )

        Caption(text = "Disabled")
        val disabled = rememberSliderState(value = 0.6f)
        Slider(state = disabled, onValueChange = {}, modifier = Modifier.testTag("SEL-04-disabled"), enabled = false)

        LegacySlider()
    }
}

@Suppress("DEPRECATION") // The value-based Slider is deprecated; it is shown on purpose (decision 2).
@Composable
private fun LegacySlider() {
    var value by rememberSaveable { mutableFloatStateOf(0.25f) }
    Caption(text = "Slider with a value instead of a state (deprecated): ${(value * 100).roundToInt()}%")
    Slider(value = value, onValueChange = { value = it }, modifier = Modifier.slider("SEL-04-legacy"))
}

@Composable
private fun RangeSliders() {
    Element(id = "SEL-05", title = "RangeSlider") {
        val price = rememberRangeSliderState(startValue = 40f, endValue = 160f, trackRange = 0f..300f)
        Caption(text = "Two thumbs: $${price.startValue.roundToInt()} to $${price.endValue.roundToInt()}")
        RangeSlider(
            state = price,
            onValueChange = { range ->
                price.startValue = range.start
                price.endValue = range.endInclusive
            },
            modifier = Modifier.slider("SEL-05-price"),
        )

        val sizes = rememberRangeSliderState(startValue = 38f, endValue = 42f, steps = 7, trackRange = 36f..44f)
        Caption(text = "Stepped: sizes ${sizes.startValue.roundToInt()} to ${sizes.endValue.roundToInt()}")
        RangeSlider(
            state = sizes,
            onValueChange = { range ->
                sizes.startValue = range.start
                sizes.endValue = range.endInclusive
            },
            modifier = Modifier.slider("SEL-05-sizes"),
        )
    }
}

@Composable
private fun VerticalSliders() {
    Element(
        id = "SEL-06",
        title = "VerticalSlider",
        note = "Drag up and down. The second one is filled from the bottom.",
    ) {
        val volume = rememberSliderState(value = 0.3f)
        val brightness = rememberSliderState(value = 60f, steps = 4, trackRange = 0f..100f)
        Row(verticalAlignment = Alignment.CenterVertically) {
            VerticalSlider(
                state = volume,
                onValueChange = { volume.value = it },
                modifier = Modifier
                    .height(200.dp)
                    .testTag("SEL-06-top-down"),
            )
            Spacer(Modifier.width(32.dp))
            VerticalSlider(
                state = brightness,
                onValueChange = { brightness.value = it },
                modifier = Modifier
                    .height(200.dp)
                    .testTag("SEL-06-bottom-up"),
                topToBottom = false,
            )
            Spacer(Modifier.width(24.dp))
            Column {
                Text(text = "Top down: ${(volume.value * 100).roundToInt()}%")
                Text(text = "Bottom up, stepped: ${brightness.value.roundToInt()}")
            }
        }
    }
}

@Composable
private fun AssistChips() {
    Element(id = "SEL-07", title = "AssistChip, ElevatedAssistChip") {
        var taps by rememberSaveable { mutableIntStateOf(0) }
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            AssistChip(
                onClick = { taps++ },
                label = { Text(text = "Track order") },
                modifier = Modifier.testTag("SEL-07-assist"),
                leadingIcon = {
                    Icon(
                        painter = painterResource(R.drawable.ic_local_shipping),
                        contentDescription = null,
                        modifier = Modifier.size(AssistChipDefaults.IconSize),
                    )
                },
            )
            ElevatedAssistChip(
                onClick = { taps++ },
                label = { Text(text = "Find a store") },
                modifier = Modifier.testTag("SEL-07-elevated"),
                leadingIcon = {
                    Icon(
                        painter = painterResource(R.drawable.ic_location_on),
                        contentDescription = null,
                        modifier = Modifier.size(AssistChipDefaults.IconSize),
                    )
                },
            )
            AssistChip(
                onClick = {},
                label = { Text(text = "Disabled") },
                enabled = false,
                leadingIcon = {
                    Icon(
                        painter = painterResource(R.drawable.ic_lock),
                        contentDescription = null,
                        modifier = Modifier.size(AssistChipDefaults.IconSize),
                    )
                },
            )
        }
        Caption(text = "Taps: $taps")
    }
}

@Composable
private fun FilterChips() {
    Element(id = "SEL-08", title = "FilterChip, ElevatedFilterChip") {
        val labels = listOf("Dresses", "Shirts", "Bags", "Shoes")
        val selected = rememberSaveable { listOf(true, false, true, false).toMutableStateList() }
        val check: @Composable (Boolean) -> (@Composable () -> Unit)? = { isSelected ->
            if (isSelected) {
                {
                    Icon(
                        painter = painterResource(R.drawable.ic_check),
                        contentDescription = null,
                        modifier = Modifier.size(FilterChipDefaults.IconSize),
                    )
                }
            } else {
                null
            }
        }
        Caption(text = "FilterChip")
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            labels.take(2).forEachIndexed { index, label ->
                FilterChip(
                    selected = selected[index],
                    onClick = { selected[index] = !selected[index] },
                    label = { Text(text = label) },
                    modifier = Modifier.testTag("SEL-08-${label.lowercase()}"),
                    leadingIcon = check(selected[index]),
                )
            }
        }
        Caption(text = "ElevatedFilterChip")
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            labels.drop(2).forEachIndexed { offset, label ->
                val index = offset + 2
                ElevatedFilterChip(
                    selected = selected[index],
                    onClick = { selected[index] = !selected[index] },
                    label = { Text(text = label) },
                    modifier = Modifier.testTag("SEL-08-${label.lowercase()}"),
                    leadingIcon = check(selected[index]),
                )
            }
        }
        Caption(
            text = "Selected: " + labels.filterIndexed { index, _ -> selected[index] }.joinToString().ifEmpty { "none" },
        )
    }
}

private val Recipients = listOf("Robin Ashby", "Mina Okafor", "Theo Lindqvist")

@Composable
private fun InputChips() {
    Element(
        id = "SEL-09",
        title = "InputChip",
        note = "Two tap targets in each chip: the chip selects, the cross removes. The names are invented.",
    ) {
        val people = rememberSaveable { Recipients.toMutableStateList() }
        var selected by rememberSaveable { mutableStateOf<String?>(null) }
        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            people.forEach { person ->
                InputChip(
                    selected = selected == person,
                    onClick = { selected = if (selected == person) null else person },
                    label = { Text(text = person) },
                    modifier = Modifier.testTag("SEL-09-${person.substringBefore(' ').lowercase()}"),
                    avatar = {
                        Box(
                            modifier = Modifier
                                .size(InputChipDefaults.AvatarSize)
                                .background(color = MaterialTheme.colorScheme.tertiary, shape = CircleShape),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text(
                                text = person.take(1),
                                style = MaterialTheme.typography.labelMedium,
                                color = MaterialTheme.colorScheme.onTertiary,
                            )
                        }
                    },
                    trailingIcon = {
                        Icon(
                            painter = painterResource(R.drawable.ic_close),
                            contentDescription = "Remove $person",
                            modifier = Modifier
                                .size(InputChipDefaults.IconSize)
                                .clickable {
                                    people.remove(person)
                                    if (selected == person) selected = null
                                },
                        )
                    },
                )
            }
        }
        if (people.size < Recipients.size) {
            TextButton(
                onClick = {
                    people.clear()
                    people.addAll(Recipients)
                },
                modifier = Modifier.testTag("SEL-09-reset"),
            ) { Text(text = "Bring them back") }
        }
        Caption(text = "Selected: ${selected ?: "nobody"}")
    }
}

@Composable
private fun SuggestionChips() {
    Element(
        id = "SEL-10",
        title = "SuggestionChip, ElevatedSuggestionChip",
        note = "A row that scrolls sideways.",
    ) {
        var picked by rememberSaveable { mutableStateOf("Nothing yet") }
        val replies = listOf("On my way", "Thanks!", "Call me", "Running late", "Sounds good", "See you there")
        Row(
            modifier = Modifier
                .horizontalScroll(rememberScrollState())
                .testTag("SEL-10-row"),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
        ) {
            replies.forEachIndexed { index, reply ->
                if (index % 2 == 0) {
                    SuggestionChip(onClick = { picked = reply }, label = { Text(text = reply) })
                } else {
                    ElevatedSuggestionChip(onClick = { picked = reply }, label = { Text(text = reply) })
                }
            }
        }
        Caption(text = "Picked: $picked")
    }
}

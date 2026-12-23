package io.rrmobile.demo.kmp.catalog.overlays

import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredWidthIn
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DatePicker
import androidx.compose.material3.DatePickerDialog
import androidx.compose.material3.DateRangePicker
import androidx.compose.material3.DisplayMode
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.ScrollField
import androidx.compose.material3.ScrollFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TimeInput
import androidx.compose.material3.TimePicker
import androidx.compose.material3.TimePickerDefaults
import androidx.compose.material3.TimePickerDialog
import androidx.compose.material3.TimePickerDialogDefaults
import androidx.compose.material3.TimePickerDisplayMode
import androidx.compose.material3.TimeScroll
import androidx.compose.material3.VibrantTimePickerDialog
import androidx.compose.material3.isInputValid
import androidx.compose.material3.rememberDatePickerState
import androidx.compose.material3.rememberDateRangePickerState
import androidx.compose.material3.rememberScrollFieldState
import androidx.compose.material3.rememberTimePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.focusProperties
import androidx.compose.ui.input.pointer.PointerEventPass
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.unit.dp
import io.rrmobile.demo.kmp.catalog.components.Caption
import io.rrmobile.demo.kmp.catalog.components.DemoFrame
import io.rrmobile.demo.kmp.catalog.components.Element
import io.rrmobile.demo.kmp.platform.calendarDay

/**
 * The date the pickers start on, so the screen looks the same on every run: 24 December 2026,
 * as the first millisecond of that day in UTC.
 */
private const val StartDateMillis: Long = 1_798_070_400_000

private val MonthNames = listOf(
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
)

/** The pickers give a date as the first millisecond of that day in UTC. Shown as "24 December 2026". */
private fun formatDate(millis: Long?): String =
    if (millis == null) {
        "none"
    } else {
        val day = calendarDay(millis)
        "${day.day} ${MonthNames[day.month - 1]} ${day.year}"
    }

private fun formatTime(hour: Int, minute: Int, is24Hour: Boolean): String {
    val minutes = minute.toString().padStart(2, '0')
    if (is24Hour) return "$hour:$minutes"
    val shown = if (hour % 12 == 0) 12 else hour % 12
    return "$shown:$minutes ${if (hour < 12) "am" else "pm"}"
}

/**
 * The date pickers are at least 360 dp wide. On a narrower page they keep that width and reach a
 * little into the page's side padding instead of being cut off.
 */
private val PickerWidth = Modifier.requiredWidthIn(min = 360.dp)

/** OVL-08: a date picked in a dialog, typed in the page, and a range picked in a frame. */
@Composable
internal fun DatePickers() {
    Element(
        id = "OVL-08",
        title = "DatePicker, DatePickerDialog, DateRangePicker",
        note = "A calendar is a large grid of small cells. In text-input mode the date is typed " +
            "into a field instead. The pencil and calendar button switches between the two.",
    ) {
        var showDialog by remember { mutableStateOf(false) }
        var picked by remember { mutableStateOf<Long?>(null) }

        OutlinedButton(onClick = { showDialog = true }, modifier = Modifier.testTag("OVL-08-open-dialog")) {
            Text(text = "Open DatePickerDialog")
        }
        ResultLine(text = "Picked in the dialog: ${formatDate(picked)}", tag = "OVL-08-result")

        if (showDialog) {
            val state = rememberDatePickerState(initialSelectedDateMillis = picked ?: StartDateMillis)
            DatePickerDialog(
                onDismissRequest = { showDialog = false },
                confirmButton = {
                    TextButton(
                        onClick = {
                            picked = state.selectedDateMillis
                            showDialog = false
                        },
                        modifier = Modifier.testTag("OVL-08-dialog-ok"),
                        enabled = state.selectedDateMillis != null,
                    ) {
                        Text(text = "OK")
                    }
                },
                dismissButton = {
                    TextButton(onClick = { showDialog = false }) { Text(text = "Cancel") }
                },
            ) {
                DatePicker(state = state)
            }
        }

        Caption(text = "DatePicker in the page, in text-input mode")
        val inputState = rememberDatePickerState(
            initialDisplayedMonthMillis = StartDateMillis,
            initialDisplayMode = DisplayMode.Input,
        )
        // No focus requester: with one, the field takes the focus as soon as the page opens, and
        // the page scrolls down to it.
        DatePicker(
            state = inputState,
            modifier = PickerWidth.testTag("OVL-08-input"),
            showModeToggle = false,
            focusRequester = null,
        )
        ResultLine(text = "Typed date: ${formatDate(inputState.selectedDateMillis)}", tag = "OVL-08-input-result")

        Caption(text = "DateRangePicker in a frame. Its months scroll inside the frame")
        val rangeState = rememberDateRangePickerState(initialDisplayedMonthMillis = StartDateMillis)
        DemoFrame(height = 480.dp, modifier = PickerWidth) {
            DateRangePicker(
                state = rangeState,
                modifier = Modifier
                    .fillMaxSize()
                    .testTag("OVL-08-range"),
                focusRequester = null,
            )
        }
        ResultLine(
            text = "Range: from ${formatDate(rangeState.selectedStartDateMillis)} " +
                "to ${formatDate(rangeState.selectedEndDateMillis)}",
            tag = "OVL-08-range-result",
        )
    }
}

/**
 * TimeInput asks for the focus as soon as it is on screen. That suits a dialog; in a page it
 * would open the keyboard and scroll the page down to the field. This holds the focus back until
 * the first touch inside.
 */
@Composable
private fun FocusAfterTouch(content: @Composable () -> Unit) {
    var touched by remember { mutableStateOf(false) }
    Box(
        modifier = Modifier
            .pointerInput(Unit) {
                awaitEachGesture {
                    awaitFirstDown(requireUnconsumed = false, pass = PointerEventPass.Initial)
                    touched = true
                }
            }
            .focusProperties { canFocus = touched },
    ) {
        content()
    }
}

/** OVL-09: the dial and the typed time, in the page and in the two dialogs. */
@Composable
internal fun TimePickers() {
    Element(
        id = "OVL-09",
        title = "TimePicker, TimeInput, TimePickerDialog, VibrantTimePickerDialog",
        note = "The dial is drawn with custom graphics: the numbers sit on a circle and a hand " +
            "points at the chosen one. TimeInput is the same time as two typed fields.",
    ) {
        Caption(text = "TimePicker: the dial, with a 12-hour clock")
        val dialState = rememberTimePickerState(initialHour = 9, initialMinute = 30, is24Hour = false)
        TimePicker(state = dialState, modifier = Modifier.testTag("OVL-09-dial"))
        ResultLine(
            text = "Dial: ${formatTime(dialState.hour, dialState.minute, is24Hour = false)}",
            tag = "OVL-09-dial-result",
        )

        Caption(text = "TimeInput: typed, with a 24-hour clock")
        val inputState = rememberTimePickerState(initialHour = 14, initialMinute = 5, is24Hour = true)
        FocusAfterTouch {
            TimeInput(state = inputState, modifier = Modifier.testTag("OVL-09-input"))
        }
        ResultLine(
            text = "Typed: ${formatTime(inputState.hour, inputState.minute, is24Hour = true)}",
            tag = "OVL-09-input-result",
        )

        Caption(text = "The same two in a dialog. The button in the dialog's corner switches between them")
        var open by remember { mutableStateOf<String?>(null) }
        var dialMode by remember { mutableStateOf(true) }
        var result by remember { mutableStateOf("No time picked in a dialog yet") }
        val dialogState = rememberTimePickerState(initialHour = 18, initialMinute = 0, is24Hour = false)
        val displayMode = if (dialMode) TimePickerDisplayMode.Picker else TimePickerDisplayMode.Input
        fun confirm(from: String) {
            result = "$from: ${formatTime(dialogState.hour, dialogState.minute, is24Hour = false)}"
            open = null
        }

        FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedButton(onClick = { open = "standard" }, modifier = Modifier.testTag("OVL-09-open-dialog")) {
                Text(text = "Open TimePickerDialog")
            }
            OutlinedButton(onClick = { open = "vibrant" }, modifier = Modifier.testTag("OVL-09-open-vibrant")) {
                Text(text = "Open VibrantTimePickerDialog")
            }
        }
        ResultLine(text = result, tag = "OVL-09-result")

        when (open) {
            "standard" -> TimePickerDialog(
                onDismissRequest = { open = null },
                confirmButton = {
                    TextButton(
                        onClick = { confirm("TimePickerDialog") },
                        modifier = Modifier.testTag("OVL-09-dialog-ok"),
                        enabled = dialogState.isInputValid,
                    ) {
                        Text(text = "OK")
                    }
                },
                title = { TimePickerDialogDefaults.Title(displayMode = displayMode) },
                modeToggleButton = {
                    TimePickerDialogDefaults.DisplayModeToggle(
                        onDisplayModeChange = { dialMode = !dialMode },
                        displayMode = displayMode,
                    )
                },
                dismissButton = { TextButton(onClick = { open = null }) { Text(text = "Cancel") } },
            ) {
                if (dialMode) TimePicker(state = dialogState) else TimeInput(state = dialogState)
            }

            "vibrant" -> VibrantTimePickerDialog(
                onDismissRequest = { open = null },
                confirmButton = {
                    TextButton(
                        onClick = { confirm("VibrantTimePickerDialog") },
                        modifier = Modifier.testTag("OVL-09-vibrant-ok"),
                        enabled = dialogState.isInputValid,
                    ) {
                        Text(text = "OK")
                    }
                },
                modeToggleButton = {
                    TimePickerDialogDefaults.DisplayModeToggle(
                        onDisplayModeChange = { dialMode = !dialMode },
                        displayMode = displayMode,
                    )
                },
                dismissButton = { TextButton(onClick = { open = null }) { Text(text = "Cancel") } },
            ) {
                if (dialMode) {
                    TimePicker(state = dialogState, shapes = TimePickerDefaults.shapes())
                } else {
                    TimeInput(state = dialogState, shapes = TimePickerDefaults.shapes())
                }
            }
        }
    }
}

/** OVL-10: values on wheels. */
@Composable
internal fun ScrollFields() {
    Element(
        id = "OVL-10",
        title = "TimeScroll, ScrollField",
        note = "Wheels of values: drag one up or down and it settles on a value. TimeScroll is " +
            "the time picker built from them; ScrollField is one wheel for any list of values.",
    ) {
        Caption(text = "TimeScroll")
        val timeState = rememberTimePickerState(initialHour = 7, initialMinute = 45, is24Hour = false)
        TimeScroll(
            state = timeState,
            shapes = TimePickerDefaults.shapes(),
            modifier = Modifier.testTag("OVL-10-time-scroll"),
        )
        ResultLine(
            text = "Wheels: ${formatTime(timeState.hour, timeState.minute, is24Hour = false)}",
            tag = "OVL-10-time-result",
        )

        Caption(text = "ScrollField: shoe sizes from 34 to 48")
        val firstSize = 34
        val sizeState = rememberScrollFieldState(itemCount = 15, index = 4)
        val colors = ScrollFieldDefaults.colors()
        Row(
            modifier = Modifier
                .background(MaterialTheme.colorScheme.surfaceContainerHighest, RoundedCornerShape(28.dp))
                .padding(12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(text = "EU", style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.width(12.dp))
            ScrollField(
                state = sizeState,
                contentDescription = "Shoe size",
                modifier = Modifier
                    .size(width = 120.dp, height = ScrollFieldDefaults.ScrollFieldHeight)
                    .testTag("OVL-10-scroll-field"),
                colors = colors,
                fieldAccessibilityDescription = { index -> "Size ${firstSize + index}" },
                field = { index, selected, enabled ->
                    Box(modifier = Modifier.fillMaxHeight(), contentAlignment = Alignment.Center) {
                        Text(
                            text = (firstSize + index).toString(),
                            style = if (selected) {
                                MaterialTheme.typography.displayMedium
                            } else {
                                MaterialTheme.typography.headlineMedium
                            },
                            color = when {
                                !enabled -> colors.disabledContentColor
                                selected -> colors.selectedContentColor
                                else -> colors.contentColor
                            },
                        )
                    }
                },
            )
        }
        Spacer(Modifier.height(4.dp))
        ResultLine(text = "Size: ${firstSize + sizeState.selectedOption}", tag = "OVL-10-size-result")
    }
}

package io.rrmobile.demo.views.catalog.overlays

import androidx.core.util.Pair
import com.google.android.material.datepicker.CalendarConstraints
import com.google.android.material.datepicker.DateValidatorPointForward
import com.google.android.material.datepicker.MaterialDatePicker
import com.google.android.material.timepicker.MaterialTimePicker
import com.google.android.material.timepicker.TimeFormat
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/*
 * OVL-08 to OVL-10: date and time pickers. The Material pickers are dialog fragments; the
 * wheels of OVL-10 are widgets in the page.
 */

private val Utc: TimeZone = TimeZone.getTimeZone("UTC")

/** The date the pickers start on, so the screen looks the same on every run: 24 December 2026. */
internal val StartDateMillis: Long = Calendar.getInstance(Utc).run {
    clear()
    set(2026, Calendar.DECEMBER, 24)
    timeInMillis
}

/** The Material pickers give a date as the first millisecond of that day in UTC. */
internal fun formatDate(millis: Long?): String =
    if (millis == null) {
        "none"
    } else {
        SimpleDateFormat("d MMMM yyyy", Locale.US).apply { timeZone = Utc }.format(Date(millis))
    }

/** A date of the platform's pickers: a year, a month from 0 and a day. */
internal fun formatDate(year: Int, month: Int, day: Int): String =
    formatDate(
        Calendar.getInstance(Utc).run {
            clear()
            set(year, month, day)
            timeInMillis
        },
    )

internal fun formatTime(hour: Int, minute: Int, is24Hour: Boolean): String {
    val minutes = minute.toString().padStart(2, '0')
    if (is24Hour) return "$hour:$minutes"
    val shown = if (hour % 12 == 0) 12 else hour % 12
    return "$shown:$minutes ${if (hour < 12) "am" else "pm"}"
}

// What was picked last. The next picker starts from it.
private const val KEY_DATE = "ovl_08_date"
private const val KEY_RANGE_START = "ovl_08_range_start"
private const val KEY_RANGE_END = "ovl_08_range_end"
private const val KEY_LIMITED_DATE = "ovl_08_limited_date"
private const val KEY_CLOCK_HOUR = "ovl_09_clock_hour"
private const val KEY_CLOCK_MINUTE = "ovl_09_clock_minute"
private const val KEY_KEYBOARD_HOUR = "ovl_09_keyboard_hour"
private const val KEY_KEYBOARD_MINUTE = "ovl_09_keyboard_minute"
private const val KEY_SIZE = "ovl_10_size"
private const val KEY_QUANTITY = "ovl_10_quantity"
private const val KEY_HOUR = "ovl_10_hour"
private const val KEY_MINUTE = "ovl_10_minute"
private const val KEY_YEAR = "ovl_10_year"
private const val KEY_MONTH = "ovl_10_month"
private const val KEY_DAY = "ovl_10_day"

private const val TAG_DATE = "ovl_08_date"
private const val TAG_RANGE = "ovl_08_range"
private const val TAG_LIMITED = "ovl_08_limited"
private const val TAG_CLOCK = "ovl_09_clock"
private const val TAG_KEYBOARD = "ovl_09_keyboard"

private val PickerTags = listOf(TAG_DATE, TAG_RANGE, TAG_LIMITED, TAG_CLOCK, TAG_KEYBOARD)

private const val FirstShoeSize = 34

/** True while no picker of the section is open: a second tap opens no second one. */
private fun OverlayRows.noPickerOpen(): Boolean =
    !dialogs.isStateSaved && PickerTags.none { dialogs.findFragmentByTag(it) != null }

/** OVL-08: the buttons that open a MaterialDatePicker. */
internal fun OverlayRows.setUpDatePickers() {
    val row = binding.ovl08
    row.ovl08OpenDialog.setOnClickListener { openDatePicker(MaterialDatePicker.INPUT_MODE_CALENDAR) }
    row.ovl08OpenInput.setOnClickListener { openDatePicker(MaterialDatePicker.INPUT_MODE_TEXT) }
    row.ovl08OpenRange.setOnClickListener { openRangePicker(MaterialDatePicker.INPUT_MODE_CALENDAR) }
    row.ovl08OpenRangeInput.setOnClickListener { openRangePicker(MaterialDatePicker.INPUT_MODE_TEXT) }
    row.ovl08OpenLimited.setOnClickListener { openLimitedPicker() }

    listenToOpenDatePickers()
}

/**
 * A picker that was open when the activity was made again is open still, but it has lost its
 * listeners: they are not part of what a fragment saves. The tag says which picker it is.
 */
@Suppress("UNCHECKED_CAST")
private fun OverlayRows.listenToOpenDatePickers() {
    (dialogs.findFragmentByTag(TAG_DATE) as? MaterialDatePicker<Long>)?.let { listenToDate(it) }
    (dialogs.findFragmentByTag(TAG_RANGE) as? MaterialDatePicker<Pair<Long, Long>>)?.let { listenToRange(it) }
    (dialogs.findFragmentByTag(TAG_LIMITED) as? MaterialDatePicker<Long>)?.let { listenToLimited(it) }
}

private fun OverlayRows.openDatePicker(inputMode: Int) {
    if (!noPickerOpen()) return
    val picker = MaterialDatePicker.Builder.datePicker()
        .setTitleText("Delivery date")
        .setSelection(state.getLong(KEY_DATE, StartDateMillis))
        .setInputMode(inputMode)
        .build()
    listenToDate(picker)
    picker.show(dialogs, TAG_DATE)
}

private fun OverlayRows.listenToDate(picker: MaterialDatePicker<Long>) {
    val line = binding.ovl08.ovl08Result
    picker.addOnPositiveButtonClickListener { millis ->
        state.putLong(KEY_DATE, millis)
        result(line, "Picked in the dialog: ${formatDate(millis)}")
    }
    picker.addOnNegativeButtonClickListener { result(line, "Date picker: Cancel") }
    picker.addOnCancelListener { result(line, "Date picker: closed without an answer") }
}

private fun OverlayRows.openRangePicker(inputMode: Int) {
    if (!noPickerOpen()) return
    val builder = MaterialDatePicker.Builder.dateRangePicker()
        .setTitleText("Away from home")
        .setInputMode(inputMode)
        // With no range picked yet the calendar opens on the month of the start date.
        .setCalendarConstraints(CalendarConstraints.Builder().setOpenAt(StartDateMillis).build())
    if (state.containsKey(KEY_RANGE_START)) {
        builder.setSelection(Pair(state.getLong(KEY_RANGE_START), state.getLong(KEY_RANGE_END)))
    }
    val picker = builder.build()
    listenToRange(picker)
    picker.show(dialogs, TAG_RANGE)
}

private fun OverlayRows.listenToRange(picker: MaterialDatePicker<Pair<Long, Long>>) {
    val line = binding.ovl08.ovl08RangeResult
    picker.addOnPositiveButtonClickListener { range ->
        state.putLong(KEY_RANGE_START, range.first)
        state.putLong(KEY_RANGE_END, range.second)
        result(line, "Range: from ${formatDate(range.first)} to ${formatDate(range.second)}")
    }
    picker.addOnNegativeButtonClickListener { result(line, "Range picker: closed with its close button") }
    picker.addOnCancelListener { result(line, "Range picker: closed with Back") }
}

private fun OverlayRows.openLimitedPicker() {
    if (!noPickerOpen()) return
    val today = MaterialDatePicker.todayInUtcMilliseconds()
    val constraints = CalendarConstraints.Builder()
        .setStart(MaterialDatePicker.thisMonthInUtcMilliseconds())
        .setValidator(DateValidatorPointForward.from(today))
        .build()
    // A date picked on an earlier day may lie in the past by now.
    val picked = state.getLong(KEY_LIMITED_DATE, today).coerceAtLeast(today)
    val picker = MaterialDatePicker.Builder.datePicker()
        .setTitleText("Pick-up date")
        .setSelection(picked)
        .setCalendarConstraints(constraints)
        .build()
    listenToLimited(picker)
    picker.show(dialogs, TAG_LIMITED)
}

private fun OverlayRows.listenToLimited(picker: MaterialDatePicker<Long>) {
    val line = binding.ovl08.ovl08LimitedResult
    picker.addOnPositiveButtonClickListener { millis ->
        state.putLong(KEY_LIMITED_DATE, millis)
        result(line, "From today on: ${formatDate(millis)}")
    }
    picker.addOnNegativeButtonClickListener { result(line, "From today on: Cancel") }
    picker.addOnCancelListener { result(line, "From today on: closed without an answer") }
}

/** OVL-09: the buttons that open a MaterialTimePicker. */
internal fun OverlayRows.setUpTimePickers() {
    val row = binding.ovl09
    row.ovl09OpenDialog.setOnClickListener { openTimePicker(keyboard = false) }
    row.ovl09OpenKeyboard.setOnClickListener { openTimePicker(keyboard = true) }
    // As with the date pickers: an open one has lost its listeners.
    (dialogs.findFragmentByTag(TAG_CLOCK) as? MaterialTimePicker)?.let { listenToTime(it, keyboard = false) }
    (dialogs.findFragmentByTag(TAG_KEYBOARD) as? MaterialTimePicker)?.let { listenToTime(it, keyboard = true) }
}

private fun OverlayRows.openTimePicker(keyboard: Boolean) {
    if (!noPickerOpen()) return
    val picker = if (keyboard) {
        MaterialTimePicker.Builder()
            .setTitleText("Enter the pick-up time")
            .setInputMode(MaterialTimePicker.INPUT_MODE_KEYBOARD)
            .setTimeFormat(TimeFormat.CLOCK_24H)
            .setHour(state.getInt(KEY_KEYBOARD_HOUR, 14))
            .setMinute(state.getInt(KEY_KEYBOARD_MINUTE, 5))
            .build()
    } else {
        MaterialTimePicker.Builder()
            .setTitleText("Select the delivery time")
            .setInputMode(MaterialTimePicker.INPUT_MODE_CLOCK)
            .setTimeFormat(TimeFormat.CLOCK_12H)
            .setHour(state.getInt(KEY_CLOCK_HOUR, 18))
            .setMinute(state.getInt(KEY_CLOCK_MINUTE, 0))
            .build()
    }
    listenToTime(picker, keyboard)
    picker.show(dialogs, if (keyboard) TAG_KEYBOARD else TAG_CLOCK)
}

private fun OverlayRows.listenToTime(picker: MaterialTimePicker, keyboard: Boolean) {
    val line = binding.ovl09.ovl09Result
    val name = if (keyboard) "Keyboard, 24-hour" else "Clock, 12-hour"
    picker.addOnPositiveButtonClickListener {
        state.putInt(if (keyboard) KEY_KEYBOARD_HOUR else KEY_CLOCK_HOUR, picker.hour)
        state.putInt(if (keyboard) KEY_KEYBOARD_MINUTE else KEY_CLOCK_MINUTE, picker.minute)
        result(line, "$name: ${formatTime(picker.hour, picker.minute, is24Hour = keyboard)}")
    }
    picker.addOnNegativeButtonClickListener { result(line, "$name: Cancel") }
    picker.addOnCancelListener { result(line, "$name: closed without an answer") }
}

/** OVL-10: the wheels in the page. */
internal fun OverlayRows.setUpWheels() {
    val row = binding.ovl10

    // None of these wheels has its value back when the page is made again: a NumberPicker
    // saves none, and the two pickers of the platform are not saved with the page. The section
    // keeps the values.
    row.ovl10Sizes.apply {
        minValue = 0
        maxValue = 14
        displayedValues = Array(15) { "EU ${FirstShoeSize + it}" }
        wrapSelectorWheel = false
        value = state.getInt(KEY_SIZE, 4)
        setOnValueChangedListener { _, _, value ->
            state.putInt(KEY_SIZE, value)
            showWheels()
        }
    }
    row.ovl10Wrap.apply {
        minValue = 1
        maxValue = 12
        wrapSelectorWheel = true
        value = state.getInt(KEY_QUANTITY, 1)
        setOnValueChangedListener { _, _, value ->
            state.putInt(KEY_QUANTITY, value)
            showWheels()
        }
    }

    row.ovl10Time.apply {
        setIs24HourView(false)
        hour = state.getInt(KEY_HOUR, 7)
        minute = state.getInt(KEY_MINUTE, 45)
        setOnTimeChangedListener { _, hour, minute ->
            state.putInt(KEY_HOUR, hour)
            state.putInt(KEY_MINUTE, minute)
            showWheels()
        }
    }
    row.ovl10Date.init(
        state.getInt(KEY_YEAR, 2026),
        state.getInt(KEY_MONTH, Calendar.DECEMBER),
        state.getInt(KEY_DAY, 24),
    ) { _, year, month, day ->
        state.putInt(KEY_YEAR, year)
        state.putInt(KEY_MONTH, month)
        state.putInt(KEY_DAY, day)
        showWheels()
    }
    showWheels()
}

/** Writes the values of the wheels under them. */
private fun OverlayRows.showWheels() {
    val row = binding.ovl10
    row.ovl10SizeResult.text = "Size: ${FirstShoeSize + row.ovl10Sizes.value}"
    row.ovl10WrapResult.text = "Quantity: ${row.ovl10Wrap.value}"
    row.ovl10TimeResult.text = "Wheels: ${formatTime(row.ovl10Time.hour, row.ovl10Time.minute, is24Hour = false)}"
    row.ovl10DateResult.text = "Date: ${formatDate(row.ovl10Date.year, row.ovl10Date.month, row.ovl10Date.dayOfMonth)}"
}

package io.rrmobile.demo.views.catalog.selection

import android.annotation.SuppressLint
import android.content.res.Resources
import android.graphics.Rect
import android.os.Bundle
import android.view.MotionEvent
import android.view.View
import android.widget.AdapterView
import android.widget.ArrayAdapter
import android.widget.CalendarView
import android.widget.CompoundButton
import android.widget.ListView
import android.widget.RadioButton
import android.widget.RadioGroup
import android.widget.RatingBar
import android.widget.SeekBar
import android.widget.Spinner
import android.widget.TextView
import android.widget.TimePicker
import androidx.appcompat.content.res.AppCompatResources
import androidx.core.view.ViewCompat
import androidx.core.view.isVisible
import com.google.android.material.checkbox.MaterialCheckBox
import com.google.android.material.chip.Chip
import com.google.android.material.slider.RangeSlider
import com.google.android.material.slider.Slider
import io.rrmobile.demo.R
import io.rrmobile.demo.databinding.ViewsCatSel01Binding
import io.rrmobile.demo.databinding.ViewsCatSel02Binding
import io.rrmobile.demo.databinding.ViewsCatSel03Binding
import io.rrmobile.demo.databinding.ViewsCatSel04Binding
import io.rrmobile.demo.databinding.ViewsCatSel05Binding
import io.rrmobile.demo.databinding.ViewsCatSel06Binding
import io.rrmobile.demo.databinding.ViewsCatSel07Binding
import io.rrmobile.demo.databinding.ViewsCatSel08Binding
import io.rrmobile.demo.databinding.ViewsCatSel09Binding
import io.rrmobile.demo.databinding.ViewsCatSel10Binding
import io.rrmobile.demo.databinding.ViewsCatSelBinding
import io.rrmobile.demo.databinding.ViewsCatSelV02Binding
import io.rrmobile.demo.databinding.ViewsCatSelV03Binding
import io.rrmobile.demo.databinding.ViewsCatSelV04Binding
import io.rrmobile.demo.databinding.ViewsCatSelV05Binding
import io.rrmobile.demo.databinding.ViewsCatSelV06Binding
import io.rrmobile.demo.databinding.ViewsCatSelV07Binding
import io.rrmobile.demo.views.catalog.components.SectionFragment
import io.rrmobile.demo.views.ui.themeColor
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.GregorianCalendar
import java.util.Locale
import kotlin.math.roundToInt
import com.google.android.material.R as MaterialR

/**
 * Catalog section SEL: checkboxes, radio buttons, switches, sliders and chips. Rows SEL-01 to
 * SEL-10, as in the Compose catalog, and SEL-V01 to SEL-V07 for the controls only Views have:
 * the older switches, SeekBar, RatingBar, Spinner, the pickers that sit in the page, choice
 * lists, and compound buttons with a look of their own.
 *
 * Every row is written in XML, one layout file a row (`views_cat_sel_01.xml` and so on): the
 * controls, their classes and their states are what the row shows. The code here is what a row
 * does when it is touched, and the line that says what was chosen.
 *
 * Every control has an ID of its own, so each one keeps its state when the activity is made
 * again. The lines are written again from the controls once they have their state back.
 */
class SelectionSectionFragment :
    SectionFragment(title = "Selection controls", route = "selection", content = R.layout.views_cat_sel) {

    // What the rows show that no view saves by itself.
    private var assistTaps = 0
    private var people = ArrayList(Recipients)
    private var picked = "Nothing yet"
    private var calendarDay = GregorianCalendar(2027, Calendar.JANUARY, 20).timeInMillis
    private var weeksDay = GregorianCalendar(2027, Calendar.FEBRUARY, 10).timeInMillis

    /** Each writes one line again from the control beside it. */
    private val lines = mutableListOf<() -> Unit>()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        savedInstanceState ?: return
        assistTaps = savedInstanceState.getInt(KEY_TAPS)
        people = savedInstanceState.getStringArrayList(KEY_PEOPLE) ?: ArrayList(Recipients)
        picked = savedInstanceState.getString(KEY_PICKED, picked)
        calendarDay = savedInstanceState.getLong(KEY_DAY, calendarDay)
        weeksDay = savedInstanceState.getLong(KEY_WEEKS_DAY, weeksDay)
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(KEY_TAPS, assistTaps)
        outState.putStringArrayList(KEY_PEOPLE, people)
        outState.putString(KEY_PICKED, picked)
        outState.putLong(KEY_DAY, calendarDay)
        outState.putLong(KEY_WEEKS_DAY, weeksDay)
    }

    override fun onSectionCreated(content: View, savedInstanceState: Bundle?) {
        val binding = ViewsCatSelBinding.bind(content)
        setUpCheckBoxes(binding.sel01)
        setUpRadioButtons(binding.sel02)
        setUpSwitches(binding.sel03)
        setUpSliders(binding.sel04)
        setUpRangeSliders(binding.sel05)
        setUpVerticalSliders(binding.sel06)
        setUpAssistChips(binding.sel07)
        setUpFilterChips(binding.sel08)
        setUpInputChips(binding.sel09)
        setUpSuggestionChips(binding.sel10)
        setUpSeekBars(binding.selV02)
        setUpRatingBars(binding.selV03)
        setUpSpinners(binding.selV04)
        setUpPickers(binding.selV05)
        setUpChoiceLists(binding.selV06)
        setUpOwnDrawables(binding.selV07)
    }

    /** The controls have their saved state back: the lines say it. */
    override fun onViewStateRestored(savedInstanceState: Bundle?) {
        super.onViewStateRestored(savedInstanceState)
        lines.forEach { it() }
    }

    override fun onDestroyView() {
        lines.clear()
        super.onDestroyView()
    }

    /** Writes a line now, and again when the controls get their saved state back. */
    private fun shown(write: () -> Unit): () -> Unit {
        lines += write
        write()
        return write
    }

    // SEL-01

    private fun setUpCheckBoxes(row: ViewsCatSel01Binding) {
        // <CheckBox> in the layout is a MaterialCheckBox on the screen: only that class has a
        // third state and an error.
        val parent = row.sel01Parent as MaterialCheckBox
        val children = listOf(row.sel01ByMail, row.sel01Texts)
        // True while one side is being set from the other, so the two do not answer each other.
        var following = false
        val parentFollows = shown {
            following = true
            parent.checkedState = when (children.count { it.isChecked }) {
                children.size -> MaterialCheckBox.STATE_CHECKED
                0 -> MaterialCheckBox.STATE_UNCHECKED
                else -> MaterialCheckBox.STATE_INDETERMINATE
            }
            following = false
        }
        parent.addOnCheckedStateChangedListener { _, state ->
            if (!following && state != MaterialCheckBox.STATE_INDETERMINATE) {
                following = true
                children.forEach { it.isChecked = state == MaterialCheckBox.STATE_CHECKED }
                following = false
            }
        }
        children.forEach { child ->
            child.setOnCheckedChangeListener { _, _ -> if (!following) parentFollows() }
        }

        row.sel01Row.setOnClickListener { row.sel01RowBox.toggle() }

        val terms = row.sel01Error as MaterialCheckBox
        val showError = shown { terms.isErrorShown = !terms.isChecked }
        terms.setOnCheckedChangeListener { _, _ -> showError() }
    }

    // SEL-02

    private fun setUpRadioButtons(row: ViewsCatSel02Binding) {
        row.sel02Group.says(row.sel02Selected, "Selected")
        row.sel02Sizes.says(row.sel02Size, "Size")

        // Rows with a bare radio button: no RadioGroup can hold them, so the rows do its work.
        val rows = listOf(
            Triple(row.sel02Row0, row.sel02Row0Radio, row.sel02Row0Text),
            Triple(row.sel02Row1, row.sel02Row1Radio, row.sel02Row1Text),
        )
        val showPayment = shown {
            val chosen = rows.firstOrNull { (_, radio, _) -> radio.isChecked }
            row.sel02Payment.text = "Payment: ${chosen?.third?.text ?: "nothing"}"
        }
        rows.forEach { (line, radio, _) ->
            line.setOnClickListener {
                rows.forEach { (_, other, _) -> other.isChecked = other === radio }
                showPayment()
            }
        }
    }

    /** Makes [line] say which button of the group is selected: "Selected: Express delivery". */
    private fun RadioGroup.says(line: TextView, what: String) {
        val show = shown {
            val selected = findViewById<RadioButton>(checkedRadioButtonId)
            line.text = "$what: ${selected?.text ?: "nothing"}"
        }
        setOnCheckedChangeListener { _, _ -> show() }
    }

    // SEL-03

    private fun setUpSwitches(row: ViewsCatSel03Binding) {
        val show = shown { row.sel03State.text = "Order updates: ${if (row.sel03Text.isChecked) "on" else "off"}" }
        row.sel03Text.setOnCheckedChangeListener { _, _ -> show() }
    }

    // SEL-04

    private fun setUpSliders(row: ViewsCatSel04Binding) {
        row.sel04Continuous.says(row.sel04ContinuousValue) { "Continuous: ${percent(it)}%" }
        row.sel04Stepped.says(row.sel04SteppedValue) { "Stepped, in tens, with tick marks: ${it.roundToInt()}" }

        AppCompatResources.getDrawable(requireContext(), R.drawable.views_cat_sel_star_thumb)?.let { star ->
            row.sel04Custom.setCustomThumbDrawable(star)
        }
        row.sel04Custom.says(row.sel04CustomValue) { "Custom thumb and track: ${it.roundToInt()} of 5 stars" }

        row.sel04Legacy.says(row.sel04LegacyValue) { "The older look (Widget.Material3.Slider.Legacy): ${percent(it)}%" }
        row.sel04Centered.says(row.sel04CenteredValue) {
            val value = it.roundToInt()
            "Centered (app:centered), filled from the middle: ${if (value > 0) "+$value" else "$value"}"
        }

        row.sel04Label.setLabelFormatter { "$${it.roundToInt()}" }
        row.sel04Label.says(row.sel04LabelValue) { "With a value label that stays (app:labelBehavior): $${it.roundToInt()}" }

        row.sel04Icon.says(row.sel04IconValue) { "With a track icon, in the medium size: ${percent(it)}%" }

        listOf(row.sel04Xsmall, row.sel04Small, row.sel04Medium, row.sel04Large, row.sel04Xlarge)
            .forEach { it.keepsSidewaysDrags() }
    }

    // SEL-05

    private fun setUpRangeSliders(row: ViewsCatSel05Binding) {
        row.sel05Price.says(row.sel05PriceValue) { from, to -> "Two thumbs: $$from to $$to" }
        row.sel05Sizes.says(row.sel05SizesValue) { from, to -> "Stepped: sizes $from to $to" }
        row.sel05Apart.setMinSeparationValue(APART)
        // When the screen runs right to left the slider lets a thumb come closer than that and
        // pass the other one. The screen then puts the thumb that is dragged back in its place.
        row.sel05Apart.addOnChangeListener(
            RangeSlider.OnChangeListener { slider, _, _ ->
                val low = slider.values[0]
                val high = slider.values[1]
                if (high - low >= APART) return@OnChangeListener
                slider.values = if (slider.activeThumbIndex == 0) {
                    val top = high.coerceAtLeast(slider.valueFrom + APART)
                    listOf(top - APART, top)
                } else {
                    val bottom = low.coerceAtMost(slider.valueTo - APART)
                    listOf(bottom, bottom + APART)
                }
            },
        )
        row.sel05Apart.says(row.sel05ApartValue) { from, to ->
            "Thumbs that stay 20 apart (setMinSeparationValue): $from to $to"
        }
    }

    // SEL-06

    private fun setUpVerticalSliders(row: ViewsCatSel06Binding) {
        row.sel06TopDown.says(row.sel06TopDownValue) { "Top down: ${percent(it)}%" }
        row.sel06BottomUp.says(row.sel06BottomUpValue) { "Bottom up, stepped: ${it.roundToInt()}" }
    }

    // SEL-07

    private fun setUpAssistChips(row: ViewsCatSel07Binding) {
        val show = shown { row.sel07Taps.text = "Taps: $assistTaps" }
        listOf(row.sel07Assist, row.sel07Elevated).forEach { chip ->
            chip.setOnClickListener {
                assistTaps++
                show()
            }
        }
    }

    // SEL-08

    private fun setUpFilterChips(row: ViewsCatSel08Binding) {
        val chips = listOf(row.sel08Dresses, row.sel08Shirts, row.sel08Bags, row.sel08Shoes)
        val show = shown {
            val selected = chips.filter { it.isChecked }.joinToString { it.text }
            row.sel08Selected.text = "Selected: ${selected.ifEmpty { "none" }}"
        }
        chips.forEach { chip -> chip.setOnCheckedChangeListener { _, _ -> show() } }

        val showSort = shown {
            val chosen = row.sel08Sort.findViewById<Chip>(row.sel08Sort.checkedChipId)
            row.sel08Sorted.text = "Sorted by: ${chosen?.text ?: "nothing"}"
        }
        row.sel08Sort.setOnCheckedStateChangeListener { _, _ -> showSort() }
    }

    // SEL-09

    private fun setUpInputChips(row: ViewsCatSel09Binding) {
        val chips = listOf(row.sel09Robin, row.sel09Mina, row.sel09Theo)
        val show = shown {
            val selected = chips.firstOrNull { it.parent != null && it.isChecked }
            row.sel09Selected.text = "Selected: ${selected?.text ?: "nobody"}"
            row.sel09Reset.isVisible = people.size < chips.size
        }
        val disc = requireContext().themeColor(MaterialR.attr.colorTertiary)
        val ink = requireContext().themeColor(MaterialR.attr.colorOnTertiary)
        chips.forEach { chip ->
            val name = chip.text.toString()
            chip.chipIcon = InitialDrawable(name.take(1), disc, ink)
            chip.closeIconContentDescription = "Remove $name"
            chip.setOnCheckedChangeListener { _, _ -> show() }
            chip.setOnCloseIconClickListener {
                chip.isChecked = false
                row.sel09People.removeView(chip)
                people.remove(name)
                show()
            }
            // Someone removed before the activity was made again stays removed.
            if (name !in people) row.sel09People.removeView(chip)
        }
        row.sel09Reset.setOnClickListener {
            row.sel09People.removeAllViews()
            chips.forEach(row.sel09People::addView)
            people = ArrayList(Recipients)
            show()
        }
        show()
    }

    // SEL-10

    private fun setUpSuggestionChips(row: ViewsCatSel10Binding) {
        val show = shown { row.sel10Picked.text = "Picked: $picked" }
        val chips = listOf(
            row.sel10Reply0, row.sel10Reply1, row.sel10Reply2, row.sel10Reply3, row.sel10Reply4, row.sel10Reply5,
        )
        chips.forEach { chip ->
            chip.setOnClickListener {
                picked = chip.text.toString()
                show()
            }
        }
    }

    // SEL-V02

    private fun setUpSeekBars(row: ViewsCatSelV02Binding) {
        row.selV02Continuous.says(row.selV02ContinuousValue) {
            "<SeekBar>, which the inflater makes an AppCompatSeekBar. Continuous: $it"
        }
        row.selV02Discrete.says(row.selV02DiscreteValue) {
            "Discrete, with tick marks (Widget.AppCompat.SeekBar.Discrete): $it of 10"
        }
        // What is loaded is never behind what is played.
        row.selV02Secondary.says(row.selV02SecondaryValue) { played ->
            val loaded = maxOf(LOADED, played)
            row.selV02Secondary.secondaryProgress = loaded
            "With a second, lighter progress behind (android:secondaryProgress): played $played%, loaded $loaded%"
        }
        row.selV02Custom.says(row.selV02CustomValue) {
            "A thumb and a progress drawable of the app, with a second progress: $it"
        }
        row.selV02Platform.says(row.selV02PlatformValue) { "<android.widget.SeekBar>, the platform's class: $it" }
        row.selV02Appcompat.says(row.selV02AppcompatValue) { "<androidx.appcompat.widget.AppCompatSeekBar>: $it" }
        row.selV02Disabled.isEnabled = false
        row.selV02PlatformDisabled.isEnabled = false
    }

    // SEL-V03

    private fun setUpRatingBars(row: ViewsCatSelV03Binding) {
        row.selV03Half.says(row.selV03HalfValue) {
            "<RatingBar>, which the inflater makes an AppCompatRatingBar. Five stars in half steps: $it of 5"
        }
        row.selV03Platform.says(row.selV03PlatformValue) {
            "<android.widget.RatingBar>, the platform's class, in whole stars: $it of 5"
        }
        row.selV03Appcompat.says(row.selV03AppcompatValue) {
            "<androidx.appcompat.widget.AppCompatRatingBar>, three stars in half steps: $it of 3"
        }
    }

    // SEL-V04

    private fun setUpSpinners(row: ViewsCatSelV04Binding) {
        row.selV04Icons.adapter = DeliveryAdapter(requireContext())
        row.selV04Disabled.isEnabled = false

        listOf(
            row.selV04Dropdown, row.selV04Dialog, row.selV04Icons, row.selV04Disabled,
            row.selV04Underlined, row.selV04Platform, row.selV04PlatformDialog, row.selV04Appcompat,
        ).forEach { it.keepsItsArrowClear() }

        // Where each spinner starts. A spinner that has its saved state back keeps that instead.
        row.selV04Dropdown.setSelection(2)
        row.selV04Dialog.setSelection(1)
        row.selV04Disabled.setSelection(2)
        row.selV04Platform.setSelection(1)
        row.selV04PlatformDialog.setSelection(2)
        row.selV04Appcompat.setSelection(3)

        row.selV04Dropdown.says(row.selV04DropdownSelected)
        row.selV04Dialog.says(row.selV04DialogSelected)
        row.selV04Icons.says(row.selV04IconsSelected)
        row.selV04Underlined.says(row.selV04UnderlinedSelected)
        row.selV04Platform.says(row.selV04PlatformSelected)
        row.selV04PlatformDialog.says(row.selV04PlatformDialogSelected)
        row.selV04Appcompat.says(row.selV04AppcompatSelected)
    }

    // SEL-V05

    private fun setUpPickers(row: ViewsCatSelV05Binding) {
        val day = SimpleDateFormat("d MMMM yyyy", Locale.US)

        val showDate = shown {
            val date = GregorianCalendar(row.selV05Date.year, row.selV05Date.month, row.selV05Date.dayOfMonth)
            row.selV05DateValue.text = "Date: ${day.format(date.time)}"
        }
        row.selV05Date.init(2027, Calendar.JANUARY, 15) { _, _, _, _ -> showDate() }
        showDate()

        fun time(hour: Int, minute: Int, pattern: String): String =
            SimpleDateFormat(pattern, Locale.US).format(GregorianCalendar(2027, Calendar.JANUARY, 15, hour, minute).time)

        row.selV05Time12.setIs24HourView(false)
        row.selV05Time12.hour = 9
        row.selV05Time12.minute = 30
        val showTime12 = shown {
            row.selV05Time12Value.text = "Time: ${time(row.selV05Time12.hour, row.selV05Time12.minute, "h:mm a")}"
        }
        row.selV05Time12.setOnTimeChangedListener { _, _, _ -> showTime12() }
        row.selV05Time12.keepsDialDrags()

        row.selV05Time24.setIs24HourView(true)
        row.selV05Time24.hour = 18
        row.selV05Time24.minute = 45
        val showTime24 = shown {
            row.selV05Time24Value.text = "Time: ${time(row.selV05Time24.hour, row.selV05Time24.minute, "HH:mm")}"
        }
        row.selV05Time24.setOnTimeChangedListener { _, _, _ -> showTime24() }
        row.selV05Time24.keepsDialDrags()

        // A CalendarView does not save its day, so the fragment does.
        val showDay = shown { row.selV05CalendarValue.text = "Day: ${day.format(calendarDay)}" }
        row.selV05Calendar.date = calendarDay
        row.selV05Calendar.setOnDateChangeListener { _, year, month, dayOfMonth ->
            calendarDay = GregorianCalendar(year, month, dayOfMonth).timeInMillis
            showDay()
        }

        // The older calendar. Its range is set here, first day then last, which is safe whatever
        // today is; then the day, which is always inside the range.
        val showWeeksDay = shown { row.selV05WeeksValue.text = "Day: ${day.format(weeksDay)}" }
        val weeks = runCatching { row.selV05WeeksStub.inflate() as CalendarView }.getOrNull()
        if (weeks == null) {
            row.selV05WeeksValue.text = "This Android has no older calendar."
            return
        }
        weeks.minDate = GregorianCalendar(2027, Calendar.JANUARY, 1).timeInMillis
        weeks.maxDate = GregorianCalendar(2027, Calendar.MARCH, 31).timeInMillis
        weeks.date = weeksDay
        weeks.setOnDateChangeListener { _, year, month, dayOfMonth ->
            weeksDay = GregorianCalendar(year, month, dayOfMonth).timeInMillis
            showWeeksDay()
        }
        // It is a list of weeks. Inside the page it scrolls only when it may take the drag from
        // the page.
        weeks.findViewById<View>(android.R.id.list)?.isNestedScrollingEnabled = true
    }

    /**
     * The hand of the clock is dragged in every direction, and the page would take a drag that
     * goes up or down. A touch that starts on the dial stays with the dial. The dial is found by
     * the name the platform gives it; where it has another name, nothing changes.
     */
    @SuppressLint("ClickableViewAccessibility", "DiscouragedApi")
    private fun TimePicker.keepsDialDrags() {
        val dial = findViewById<View>(Resources.getSystem().getIdentifier("radial_picker", "id", "android")) ?: return
        dial.setOnTouchListener { view, event ->
            if (event.actionMasked == MotionEvent.ACTION_DOWN) view.parent?.requestDisallowInterceptTouchEvent(true)
            false
        }
    }

    // SEL-V06

    private fun setUpChoiceLists(row: ViewsCatSelV06Binding) {
        row.selV06Single.offers(
            android.R.layout.simple_list_item_single_choice,
            listOf("Standard delivery", "Express delivery", "Pick up in store"),
            row.selV06SingleChosen,
            checked = 0,
        )
        row.selV06Multiple.offers(
            android.R.layout.simple_list_item_multiple_choice,
            listOf("By email", "By text message", "By post"),
            row.selV06MultipleChosen,
            checked = 0,
        )
        row.selV06Checked.offers(
            android.R.layout.simple_list_item_checked,
            listOf("Black", "Sand", "Olive"),
            row.selV06CheckedChosen,
            checked = 1,
        )

        val showAlone = shown { row.selV06AloneState.text = "Newsletter: ${if (row.selV06Alone.isChecked) "yes" else "no"}" }
        row.selV06Alone.setOnClickListener {
            row.selV06Alone.toggle()
            showAlone()
        }
    }

    /**
     * Fills a choice list with [items] in the platform's row [layout], checks one row, and makes
     * [line] say what is checked. The list itself keeps what is checked.
     */
    private fun ListView.offers(layout: Int, items: List<String>, line: TextView, checked: Int) {
        adapter = ArrayAdapter(requireContext(), layout, items)
        setItemChecked(checked, true)
        val show = shown {
            val chosen = items.filterIndexed { index, _ -> isItemChecked(index) }.joinToString()
            line.text = "Chosen: ${chosen.ifEmpty { "nothing" }}"
        }
        setOnItemClickListener { _, _, _, _ -> show() }
    }

    // SEL-V07

    private fun setUpOwnDrawables(row: ViewsCatSelV07Binding) {
        val pills = listOf(row.selV07PillS, row.selV07PillM, row.selV07PillL)
        val show = shown {
            val wrapping = row.selV07Wrap.findViewById<RadioButton>(row.selV07Wrap.checkedRadioButtonId)
            val sizes = pills.filter { it.isChecked }.joinToString { it.text }
            row.selV07State.text = "Wishlist: ${yesNo(row.selV07Heart)}. Wrapping: ${wrapping?.text ?: "nothing"}. " +
                "Sizes: ${sizes.ifEmpty { "none" }}. Receipt: ${yesNo(row.selV07End)}"
        }
        (pills + row.selV07Heart + row.selV07End).forEach { box -> box.setOnCheckedChangeListener { _, _ -> show() } }
        row.selV07Wrap.setOnCheckedChangeListener { _, _ -> show() }
    }

    // What several rows share

    /** Makes [line] say the slider's value, now and while the slider is dragged. */
    private fun Slider.says(line: TextView, text: (Float) -> String) {
        val show = shown { line.text = text(value) }
        addOnChangeListener(Slider.OnChangeListener { _, _, _ -> show() })
        keepsSidewaysDrags()
    }

    /** Makes [line] say the two values of the range slider, now and while a thumb is dragged. */
    private fun RangeSlider.says(line: TextView, text: (Int, Int) -> String) {
        val show = shown { line.text = text(values[0].roundToInt(), values[1].roundToInt()) }
        addOnChangeListener(RangeSlider.OnChangeListener { _, _, _ -> show() })
        keepsSidewaysDrags()
    }

    /**
     * A slider starts close to the edge of the screen, where a sideways drag would begin the
     * system's back gesture. This keeps that gesture off the slider, as the Compose catalog does
     * for its sliders. A SeekBar does it for its own thumb.
     */
    private fun View.keepsSidewaysDrags() {
        addOnLayoutChangeListener { view, left, top, right, bottom, _, _, _, _ ->
            ViewCompat.setSystemGestureExclusionRects(view, listOf(Rect(0, 0, right - left, bottom - top)))
        }
    }

    /** Makes [line] say the seek bar's progress, now and while the seek bar is dragged. */
    private fun SeekBar.says(line: TextView, text: (Int) -> String) {
        val show = shown { line.text = text(progress) }
        setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
            override fun onProgressChanged(bar: SeekBar, progress: Int, fromUser: Boolean) = show()
            override fun onStartTrackingTouch(bar: SeekBar) = Unit
            override fun onStopTrackingTouch(bar: SeekBar) = Unit
        })
    }

    /** Makes [line] say the rating, as "3" or "3.5", now and when it changes. */
    private fun RatingBar.says(line: TextView, text: (String) -> String) {
        val show = shown {
            val stars = if (rating % 1f == 0f) rating.toInt().toString() else rating.toString()
            line.text = text(stars)
        }
        setOnRatingBarChangeListener { _, _, _ -> show() }
    }

    /**
     * A spinner takes the room for its arrow from its background, as a left and a right padding.
     * When the screen runs right to left the arrow changes sides and the padding does not, so the
     * arrow is drawn over the text. This says the same padding again as start and end.
     */
    private fun Spinner.keepsItsArrowClear() = setPaddingRelative(paddingLeft, paddingTop, paddingRight, paddingBottom)

    /**
     * Makes [line] say the row the spinner shows. A spinner reports its row when it is first laid
     * out, with its saved state, and whenever another row is chosen.
     */
    private fun Spinner.says(line: TextView) {
        onItemSelectedListener = object : AdapterView.OnItemSelectedListener {
            override fun onItemSelected(parent: AdapterView<*>, view: View?, position: Int, id: Long) {
                line.text = "Selected: ${parent.getItemAtPosition(position)}"
            }

            override fun onNothingSelected(parent: AdapterView<*>) = Unit
        }
    }

    private fun yesNo(button: CompoundButton): String = if (button.isChecked) "yes" else "no"

    private fun percent(fraction: Float): Int = (fraction * 100).roundToInt()

    private companion object {
        const val KEY_TAPS = "sel_07_taps"
        const val KEY_PEOPLE = "sel_09_people"
        const val KEY_PICKED = "sel_10_picked"
        const val KEY_DAY = "sel_v05_day"
        const val KEY_WEEKS_DAY = "sel_v05_weeks_day"

        /** SEL-05: the smallest distance between the two thumbs of the third range slider. */
        const val APART = 20f

        /** SEL-V02: how much of the track with two values is loaded at the start, in percent. */
        const val LOADED = 60

        /** SEL-09: the people of the input chips. The names are invented. */
        val Recipients = listOf("Robin Ashby", "Mina Okafor", "Theo Lindqvist")
    }
}
